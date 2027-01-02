import { mkdirSync, readFileSync, writeFileSync } from "node:fs";
import { defineConfig } from "@vscode/test-cli";

// Path of the agilels binary under test (set by `make test-vscode-integration`).
const serverPath = process.env.AGILELS_PATH ?? "";

// @vscode/test-cli cannot apply settings, so write them to the user settings
// of the default user data dir used by the test instances.
mkdirSync(".vscode-test/user-data/User", { recursive: true });
writeFileSync(
  ".vscode-test/user-data/User/settings.json",
  JSON.stringify({
    "mdagile.serverPath": serverPath,
    "chat.disableAIFeatures": true,
    "telemetry.telemetryLevel": "off",
    "workbench.enableExperiments": false,
    "update.mode": "none",
    "extensions.autoCheckUpdates": false,
    "extensions.autoUpdate": false,
  }),
);

// Pinned, so the tests do not change with every VS Code release. Bump
// deliberately. (The extension supports `engines.vscode` in package.json.)
const VSCODE_VERSION = "1.151.1";

const base = {
  version: VSCODE_VERSION,
  // Use the prepared executable directly: the offline runner must not download.
  useInstallation:
    process.env.VSCODE_TEST_OFFLINE === "1"
      ? { fromPath: readFileSync(".vscode-test/executable-path", "utf8") }
      : undefined,
  launchArgs: [
    "--disable-extensions",
    "--disable-workspace-trust",
    "--no-sandbox",
  ],
  mocha: { ui: "tdd", timeout: 60_000 },
};

export default defineConfig([
  {
    ...base,
    label: "single",
    files: "out-test/single.test.js",
    workspaceFolder: "test/fixtures/single",
  },
  {
    ...base,
    label: "multi",
    files: "out-test/multi.test.js",
    workspaceFolder: "test/fixtures/multi/multi.code-workspace",
  },
]);
