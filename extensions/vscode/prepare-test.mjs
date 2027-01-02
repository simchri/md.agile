import { writeFileSync } from "node:fs";
import { downloadAndUnzipVSCode } from "@vscode/test-electron";
import config from "./.vscode-test.mjs";

const executablePath = await downloadAndUnzipVSCode(config[0].version);
writeFileSync(".vscode-test/executable-path", executablePath);
