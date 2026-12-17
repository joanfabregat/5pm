import { readFileSync, readdirSync } from "node:fs";
import { dirname, join } from "node:path";
import { defineConfig, type Plugin } from "vite";
import react from "@vitejs/plugin-react";
import tailwindcss from "@tailwindcss/vite";

/** Writes licenses.txt: the licence of every package in the build, and of the font. */
function licenses(): Plugin {
  return {
    name: "licenses",
    apply: "build",
    generateBundle() {
      const root = dirname(new URL(import.meta.url).pathname);
      // Its base styles are in the CSS, but its plugin doesn't list it as a module.
      const folders = new Set<string>([join(root, "node_modules/tailwindcss")]);
      for (const id of this.getModuleIds()) {
        const match = /^\0?(.*\/node_modules\/(?:@[^/]+\/)?[^/]+)\//.exec(id);
        if (match) folders.add(match[1]);
      }
      const sections = [...folders].sort().map((folder) => {
        const { name, version, license } = JSON.parse(readFileSync(join(folder, "package.json"), "utf8"));
        const file = readdirSync(folder).find((f) => /^licen[cs]e/i.test(f));
        if (!file) throw new Error(`${name} has no licence file`);
        return `${name} ${version} (${license})\n\n${readFileSync(join(folder, file), "utf8").trim()}`;
      });
      const font = readFileSync(join(root, "public/fonts/OFL.txt"), "utf8");
      sections.push(`Space Grotesk (OFL-1.1), https://github.com/floriankarsten/space-grotesk\n\n${font.trim()}`);
      this.emitFile({
        type: "asset",
        fileName: "licenses.txt",
        source: `5pm uses this open-source software. Thank you to its authors.\n\n${sections.join(`\n\n${"=".repeat(78)}\n\n`)}\n`,
      });
    },
  };
}

// https://vite.dev/config/
export default defineConfig({
  plugins: [react(), tailwindcss(), licenses()],
});
