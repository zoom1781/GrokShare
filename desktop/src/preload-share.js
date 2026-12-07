const { contextBridge, ipcRenderer } = require('electron');

contextBridge.exposeInMainWorld('share', {
  submit: (text) => ipcRenderer.invoke('share-submit', text),
  cancel: () => ipcRenderer.send('share-cancel'),
});
