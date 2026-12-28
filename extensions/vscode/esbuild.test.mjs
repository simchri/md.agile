import * as esbuild from "esbuild";

// Bundles the integration test suites for the VS Code extension host.
await esbuild.build({
  entryPoints: ["test/suite/single.test.ts", "test/suite/multi.test.ts"],
  outdir: "out-test",
  bundle: true,
  platform: "node",
  format: "cjs",
  target: "node20",
  external: ["vscode", "mocha"],
  sourcemap: true,
  logLevel: "info",
});
