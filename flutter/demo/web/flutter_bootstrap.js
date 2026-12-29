{{flutter_js}}
{{flutter_build_config}}
const load = document.getElementById('load'), step = document.getElementById('step');
const fail = (e) => { step.textContent = '開けませんでした。ページを開き直してください。（' + (e && e.message || e) + '）'; };
_flutter.loader.load({
  config: { renderer: 'canvaskit', canvasKitBaseUrl: 'canvaskit/' },
  onEntrypointLoaded: async (init) => {
    try {
      step.textContent = '2 つのうち 2 つ目。描く部品と書体を読んでいます';
      load.style.setProperty('--p', '45%');
      const app = await init.initializeEngine();
      load.style.setProperty('--p', '95%');
      await app.runApp();
      load.remove();
    } catch (e) { fail(e); }
  },
}).catch(fail);
