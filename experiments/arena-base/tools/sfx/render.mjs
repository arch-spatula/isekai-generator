// Renders sounds.json into ../../assets/sfx/<name>.wav with jsfxr. Every random choice (the preset's and the
// noise waveform's) comes from the sound's seed, so the same file comes out each time.
//   node render.mjs
import { readFileSync, writeFileSync, mkdirSync } from "node:fs";
import { createRequire } from "node:module";

const require = createRequire(import.meta.url);
const { sfxr, Params } = require("jsfxr");
const here = new URL(".", import.meta.url);
const out = new URL("../../assets/sfx/", here);
mkdirSync(out, { recursive: true });

function seeded(seed) {
  let a = seed >>> 0;
  return () => {
    a = (a + 0x6d2b79f5) >>> 0;
    let t = a;
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  };
}

const sounds = JSON.parse(readFileSync(new URL("sounds.json", here), "utf8"));
const random = Math.random;
for (const [name, sound] of Object.entries(sounds)) {
  if (name.startsWith("_")) continue;
  Math.random = seeded(sound.seed);
  const params = sound.preset ? sfxr.generate(sound.preset) : new Params();
  Object.assign(params, sound.set, { sample_rate: 44100, sample_size: 16 });
  const uri = sfxr.toWave(params).dataURI;
  writeFileSync(new URL(`${name}.wav`, out), Buffer.from(uri.split(",")[1], "base64"));
}
Math.random = random;
console.log(`rendered ${Object.keys(sounds).filter((name) => !name.startsWith("_")).length} sounds`);
