const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('grokshare', {
  nav: (action) => ipcRenderer.send('nav', action),
  onState: (cb) => ipcRenderer.on('nav-state', (_e, state) => cb(state)),
});
