"use strict";
const screen = document.getElementById("screen");
const ctx = screen.getContext("2d");
const start = document.getElementById("start");
const restart = document.getElementById("restart");
const status = document.getElementById("status");
const buttons = [...document.querySelectorAll("[data-key]")];
const keyMap = {KeyW:87, KeyS:83, ArrowUp:265, ArrowDown:264, Space:32, Escape:256};
let ci = null;
let generation = 0;
let frameBuffer = null;
let held = new Set();
function releaseKeys() {
  for (const code of held) ci?.sendKeyEvent(code, false);
  held.clear();
}
function resetScreen() {
  ctx.fillStyle = "#000";
  ctx.fillRect(0,0,screen.width,screen.height);
  frameBuffer = null;
}
function key(code, down) {
  if (!ci) return;
  if (down) held.add(code);
  else held.delete(code);
  ci.sendKeyEvent(code, down);
}
async function finishGame() {
  if (!ci) return;
  const instance=ci;
  releaseKeys();
  instance.simulateKeyPress(256); // the original DOS program's Escape handler
  status.textContent="Ending match…";
  setControls(false);
  restart.disabled=true;
  const current=++generation;
  ci=null;
  await new Promise(resolve => setTimeout(resolve,300));
  try { await instance.exit(); } catch (err) { console.warn("Emulator cleanup:",err); }
  if(current !== generation) return;
  status.textContent="Game ended. Start a new match.";
  start.disabled=false; restart.disabled=false;
}
function setControls(active) {
  buttons.forEach(button => { button.disabled = !active; });
}
function render(rgb, rgba) {
  if (rgb && rgb.length === screen.width * screen.height * 3) {
    frameBuffer ||= ctx.createImageData(screen.width,screen.height);
    for (let i=0,j=0;i<rgb.length;i+=3,j+=4) {
      frameBuffer.data[j]=rgb[i]; frameBuffer.data[j+1]=rgb[i+1];
      frameBuffer.data[j+2]=rgb[i+2]; frameBuffer.data[j+3]=255;
    }
  } else if (rgba && rgba.length === screen.width * screen.height * 4) {
    frameBuffer ||= ctx.createImageData(screen.width,screen.height);
    frameBuffer.data.set(rgba);
  } else return;
  ctx.putImageData(frameBuffer,0,0);
}
async function boot() {
  const current = ++generation;
  start.disabled = true;
  restart.disabled = true;
  setControls(false);
  status.textContent = "Loading DOS emulator…";
  releaseKeys();
  if (ci) {
    const old = ci; ci=null;
    try { await old.exit(); } catch (err) { console.warn("Old emulator cleanup:",err); }
  }
  resetScreen();
  try {
    if (!window.emulators) throw new Error("Emulator library unavailable.");
    emulators.pathPrefix = "https://cdn.jsdelivr.net/npm/emulators@8.5.3/dist/";
    const response = await fetch("./pong.jsdos");
    if (!response.ok) throw new Error("Game bundle unavailable.");
    const instance = await emulators.dosboxWorker(new Uint8Array(await response.arrayBuffer()));
    if (current !== generation) { await instance.exit(); return; }
    ci=instance;
    ci.mute();
    ci.events().onFrameSize((w,h) => {
      if (current !== generation || !w || !h) return;
      screen.width=w; screen.height=h; frameBuffer=null;
    });
    ci.events().onFrame((rgb,rgba) => {
      if (current === generation) render(rgb,rgba);
    });
    ci.events().onExit(() => {
      if (current !== generation) return;
      ci=null; held.clear(); start.disabled=false; restart.disabled=false;
      setControls(false); status.textContent="Game ended. Start a new match.";
    });
    ci.events().onMessage((type,...args) => {
      // DOSBox reports its normal [LOG_*] diagnostic stream using the error channel.
      if (type === "error" && String(args[0]).startsWith("[LOG_")) console.debug("DOSBox:",...args);
      else if (type === "error") console.error("DOS emulator:",...args);
    });
    if (ci.width() > 0 && ci.height() > 0) {
      screen.width=ci.width(); screen.height=ci.height();
      frameBuffer=null;
    }
    status.textContent="Game running — use the controls.";
    restart.disabled=false;
    setControls(true);
    screen.focus();
  } catch (err) {
    if (current !== generation) return;
    console.error(err);
    status.textContent="Unable to start. Check connection and refresh or try again.";
    start.disabled=false;
  }
}
screen.addEventListener("keydown", event => {
  const code=keyMap[event.code];
  if (code === undefined || !ci) return;
  event.preventDefault();
  if (code === 256) { void finishGame(); return; }
  key(code,true);
});
screen.addEventListener("keyup", event => {
  const code=keyMap[event.code];
  if (code === undefined || !ci) return;
  event.preventDefault();
  key(code,false);
});
screen.addEventListener("blur",releaseKeys);
window.addEventListener("blur",releaseKeys);
for (const button of buttons) {
  button.addEventListener("click", () => {
    if (!ci) return;
    if (Number(button.dataset.key) === 256) { void finishGame(); return; }
    ci.simulateKeyPress(Number(button.dataset.key));
    screen.focus();
  });
}
start.addEventListener("click",boot);
restart.addEventListener("click",boot);
resetScreen();
setControls(false);
