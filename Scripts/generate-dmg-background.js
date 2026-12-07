const sharp = require("sharp");
const fs = require("fs");
const path = require("path");

const w = 800;
const h = 500;
const svg = `<?xml version="1.0" encoding="UTF-8"?>
<svg width="${w}" height="${h}" viewBox="0 0 ${w} ${h}" xmlns="http://www.w3.org/2000/svg">
  <rect width="100%" height="100%" fill="#1a1a1a"/>
  <text x="400" y="58" text-anchor="middle" font-family="-apple-system, Helvetica, Arial, sans-serif" font-size="28" font-weight="700" fill="#ffffff">Double-click Install Grok for macOS</text>
  <text x="400" y="96" text-anchor="middle" font-family="-apple-system, Helvetica, Arial, sans-serif" font-size="16" fill="#c8c8c8">If you see Done and Move to Trash:</text>
  <text x="400" y="122" text-anchor="middle" font-family="-apple-system, Helvetica, Arial, sans-serif" font-size="16" fill="#ffffff">1. Click Done  (not Move to Trash)</text>
  <text x="400" y="148" text-anchor="middle" font-family="-apple-system, Helvetica, Arial, sans-serif" font-size="16" fill="#ffffff">2. Open System Settings → Privacy &amp; Security</text>
  <text x="400" y="174" text-anchor="middle" font-family="-apple-system, Helvetica, Arial, sans-serif" font-size="16" fill="#ffffff">3. Scroll down → Open Anyway → Open</text>
  <path d="M400 210 L400 268" stroke="#ffffff" stroke-width="6" stroke-linecap="round"/>
  <path d="M400 278 L372 246 L428 246 Z" fill="#ffffff"/>
  <text x="400" y="430" text-anchor="middle" font-family="-apple-system, Helvetica, Arial, sans-serif" font-size="14" fill="#9a9a9a">Apple shows that warning because this download is not notarized.</text>
  <text x="400" y="452" text-anchor="middle" font-family="-apple-system, Helvetica, Arial, sans-serif" font-size="14" fill="#9a9a9a">After Open Anyway once, next opens are normal.</text>
</svg>`;

const out = path.join(__dirname, "dmg-background.png");
sharp(Buffer.from(svg))
  .png()
  .toFile(out)
  .then(() => console.log("wrote", out, fs.statSync(out).size));
