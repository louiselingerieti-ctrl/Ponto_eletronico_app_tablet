// Detecção de rosto e foto do ponto por código no navegador (versão web do
// terminal). Só o DETECTOR (YuNet) roda aqui: o reconhecimento facial (SFace)
// não existe na web. Nada sai do navegador: o quadro vira, no máximo, a foto
// JPEG que o Dart guarda e envia ao RH, como no Android.
//
// Mesmo preparo do Android (FaceEnginePlugin.kt) e do backend
// (onnx-face-embedder.ts): entrada 1×3×640×640 BGR 0–255, imagem em pé
// encaixada no canto superior esquerdo (escala = 640 / maior lado, sobra
// preta), amostragem bilinear com centro de pixel. As células devolvidas têm
// 19 valores (stride, linha, coluna, cls, obj, bbox×4, kps×10), já filtradas
// pelo limiar, e são decodificadas no Dart por decodeYunet, igual ao Android.
(function () {
  'use strict';
  const DET = 640;
  const STRIDES = [8, 16, 32];
  const OUTPUTS = ['cls_8', 'cls_16', 'cls_32', 'obj_8', 'obj_16', 'obj_32', 'bbox_8', 'bbox_16', 'bbox_32', 'kps_8', 'kps_16', 'kps_32'];
  const input = new Float32Array(3 * DET * DET);
  let session = null;
  let inputName = null;
  let busy = false;

  function ortReady() {
    if (typeof ort === 'undefined') throw new Error('onnxruntime-web não carregou');
    ort.env.wasm.wasmPaths = new URL('ort/', document.baseURI).href;
    // Vários núcleos só com isolamento (COOP/COEP); sem ele, um só.
    ort.env.wasm.numThreads = self.crossOriginIsolated ? Math.min(4, navigator.hardwareConcurrency || 1) : 1;
  }

  async function loadDetector(url) {
    ortReady();
    const s = await ort.InferenceSession.create(url, { executionProviders: ['wasm'] });
    const missing = OUTPUTS.filter((o) => !s.outputNames.includes(o));
    if (missing.length) {
      await s.release();
      throw new Error('detector sem as saídas ' + missing.join(','));
    }
    if (session) await session.release();
    session = s;
    inputName = s.inputNames[0];
  }

  function frame(rgba, w, h, rotation) {
    if (!(w > 0 && h > 0)) throw new Error('tamanho inválido');
    if (!rgba || rgba.length < w * h * 4) throw new Error('quadro RGBA incompleto');
    if (![0, 90, 180, 270].includes(rotation)) throw new Error('rotação inválida');
    const turned = rotation === 90 || rotation === 270;
    return { rgba, w, h, rotation, uw: turned ? h : w, uh: turned ? w : h };
  }

  // Ponto (x, y) da imagem EM PÉ → canal k (0=R, 1=G, 2=B) do quadro, bilinear com borda presa.
  function sample(f, x, y, k) {
    let rx, ry;
    switch (f.rotation) {
      case 90: rx = y; ry = f.h - 1 - x; break;
      case 180: rx = f.w - 1 - x; ry = f.h - 1 - y; break;
      case 270: rx = f.w - 1 - y; ry = x; break;
      default: rx = x; ry = y;
    }
    const fx = Math.min(f.w - 1, Math.max(0, rx));
    const fy = Math.min(f.h - 1, Math.max(0, ry));
    const x0 = Math.floor(fx), y0 = Math.floor(fy);
    const x1 = Math.min(x0 + 1, f.w - 1), y1 = Math.min(y0 + 1, f.h - 1);
    const ax = fx - x0, ay = fy - y0;
    const d = f.rgba;
    const p = (px, py) => d[(py * f.w + px) * 4 + k];
    const top = p(x0, y0) * (1 - ax) + p(x1, y0) * ax;
    const bottom = p(x0, y1) * (1 - ax) + p(x1, y1) * ax;
    return top * (1 - ay) + bottom * ay;
  }

  async function detect(rgba, w, h, rotation, threshold) {
    const t0 = performance.now();
    if (!session) throw new Error('detector não carregado');
    if (busy) throw new Error('detector ocupado');
    const f = frame(rgba, w, h, rotation);
    busy = true;
    try {
      const scale = DET / Math.max(f.uw, f.uh);
      const plane = DET * DET;
      input.fill(0);
      const fw = Math.min(DET, Math.round(f.uw * scale));
      const fh = Math.min(DET, Math.round(f.uh * scale));
      for (let v = 0; v < fh; v++) {
        const y = Math.min(f.uh - 1, Math.max(0, (v + 0.5) / scale - 0.5));
        for (let u = 0; u < fw; u++) {
          const x = Math.min(f.uw - 1, Math.max(0, (u + 0.5) / scale - 0.5));
          const i = v * DET + u;
          input[i] = sample(f, x, y, 2); // B
          input[plane + i] = sample(f, x, y, 1); // G
          input[2 * plane + i] = sample(f, x, y, 0); // R
        }
      }
      const t1 = performance.now();
      const out = await session.run({ [inputName]: new ort.Tensor('float32', input, [1, 3, DET, DET]) });
      const cells = [];
      STRIDES.forEach((stride, i) => {
        const cols = DET / stride;
        const n = cols * cols;
        const cls = out[OUTPUTS[i]].data, obj = out[OUTPUTS[3 + i]].data;
        const bbox = out[OUTPUTS[6 + i]].data, kps = out[OUTPUTS[9 + i]].data;
        for (let idx = 0; idx < n; idx++) {
          const c = cls[idx], o = obj[idx];
          if (Math.sqrt(Math.min(1, Math.max(0, c)) * Math.min(1, Math.max(0, o))) < threshold) continue;
          cells.push(stride, Math.floor(idx / cols), idx % cols, c, o);
          for (let k = 0; k < 4; k++) cells.push(bbox[idx * 4 + k]);
          for (let k = 0; k < 10; k++) cells.push(kps[idx * 10 + k]);
        }
      });
      const t2 = performance.now();
      return { cells: new Float32Array(cells), scale, width: f.uw, height: f.uh, inferenceMs: Math.round(t2 - t1), totalMs: Math.round(t2 - t0) };
    } finally {
      busy = false;
    }
  }

  // JPEG do quadro em pé, lado maior ≤ maxSide. Baixa a qualidade de 10 em 10
  // (até 40) até caber em maxBytes; se não couber, erro "jpeg_too_large".
  async function jpeg(rgba, w, h, rotation, maxSide, quality, maxBytes) {
    const f = frame(rgba, w, h, rotation);
    if (!(maxSide >= 64 && maxSide <= 4096)) throw new Error('maxSide inválido');
    const src = document.createElement('canvas');
    src.width = w;
    src.height = h;
    src.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(rgba.buffer, rgba.byteOffset, w * h * 4), w, h), 0, 0);
    const scale = Math.min(1, maxSide / Math.max(f.uw, f.uh));
    const dst = document.createElement('canvas');
    dst.width = Math.max(1, Math.round(f.uw * scale));
    dst.height = Math.max(1, Math.round(f.uh * scale));
    const ctx = dst.getContext('2d');
    ctx.imageSmoothingQuality = 'high';
    ctx.translate(dst.width / 2, dst.height / 2);
    ctx.rotate((rotation * Math.PI) / 180);
    ctx.scale(scale, scale);
    ctx.drawImage(src, -w / 2, -h / 2);
    let q = Math.min(95, Math.max(40, quality));
    for (;;) {
      const blob = await new Promise((done) => dst.toBlob(done, 'image/jpeg', q / 100));
      if (!blob) throw new Error('o navegador não gerou o JPEG');
      if (blob.size <= maxBytes) return new Uint8Array(await blob.arrayBuffer());
      if (q <= 40) throw new Error('jpeg_too_large');
      q = Math.max(40, q - 10);
    }
  }

  async function close() {
    if (session) await session.release();
    session = null;
  }

  self.pontoFace = Object.freeze({ loadDetector, detect, jpeg, close });
})();
