// Botão "Instalar app" do terminal, só no computador (Chrome/Edge).
// O navegador pode avisar que dá para instalar (beforeinstallprompt) antes de o
// Flutter abrir; por isso o aviso é guardado aqui. Quem usa: lib/app/ui/install_app_web.dart.
(() => {
  // Tablet Android costuma pedir o "site para computador" e se passa por Linux: Linux com toque fica de fora.
  const platform = navigator.userAgentData?.platform ?? '';
  const desktop = ['Windows', 'macOS', 'Chrome OS'].includes(platform) || (platform === 'Linux' && navigator.maxTouchPoints === 0);

  let pending = null;
  const api = {
    onChange: null,
    onInstalled: null,
    available: () => pending !== null,
    // O navegador só aceita um uso por aviso; se a pessoa cancelar, ele manda outro.
    prompt: async () => {
      const event = pending;
      if (event === null) return;
      pending = null;
      api.onChange?.();
      await event.prompt();
    },
  };
  window.pontoInstall = api;
  if (!desktop) return;

  addEventListener('beforeinstallprompt', (event) => {
    event.preventDefault();
    pending = event;
    api.onChange?.();
  });
  addEventListener('appinstalled', () => {
    pending = null;
    api.onChange?.();
    api.onInstalled?.();
  });
})();
