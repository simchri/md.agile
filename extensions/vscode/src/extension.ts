import * as vscode from "vscode";
import {
  LanguageClient,
  type LanguageClientOptions,
  type ServerOptions,
} from "vscode-languageclient/node";

let client: LanguageClient | undefined;

const TASK_FILE = /\.agile\.md$/;

// A file has only one language id and `.agile.md` files must stay `markdown`
// (so all Markdown tooling keeps working). This context key lets keybindings
// and menus target mdagile files only: `"when": "mdagile.isTaskFile"`.
function updateTaskFileContext(editor: vscode.TextEditor | undefined): void {
  const isTaskFile =
    editor !== undefined && TASK_FILE.test(editor.document.fileName);
  void vscode.commands.executeCommand(
    "setContext",
    "mdagile.isTaskFile",
    isTaskFile,
  );
}

export async function activate(
  context: vscode.ExtensionContext,
): Promise<void> {
  updateTaskFileContext(vscode.window.activeTextEditor);
  context.subscriptions.push(
    vscode.window.onDidChangeActiveTextEditor(updateTaskFileContext),
  );

  const serverOptions: ServerOptions = { command: "agilels", args: [] };
  const clientOptions: LanguageClientOptions = {
    // The server also validates the config files it tracks (CONFIG_FILE_NAMES
    // in crates/cli/src/config/mod.rs), which are not Markdown.
    documentSelector: [
      { scheme: "file", pattern: "**/*.agile.md" },
      { scheme: "file", pattern: "**/mdagile.toml" },
      { scheme: "file", pattern: "**/.mdagile.toml" },
    ],
  };

  client = new LanguageClient(
    "mdagile",
    "mdagile",
    serverOptions,
    clientOptions,
  );
  await client.start();
}

export async function deactivate(): Promise<void> {
  await client?.stop();
}
