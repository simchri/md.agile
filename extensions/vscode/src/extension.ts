import * as vscode from "vscode";
import { ClientManager } from "./clients";
import { registerJumpCommands } from "./jump";
import { registerJumpUi } from "./jumpUi";

const TASK_FILE = /\.agile\.md$/;

let manager: ClientManager | undefined;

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
  const output = vscode.window.createOutputChannel("mdagile", { log: true });
  const clients = new ClientManager(output);
  manager = clients;

  const restart = async (): Promise<void> => {
    await clients.restart();
  };

  updateTaskFileContext(vscode.window.activeTextEditor);
  context.subscriptions.push(
    output,
    vscode.window.onDidChangeActiveTextEditor(updateTaskFileContext),
    vscode.workspace.onDidChangeWorkspaceFolders(() => void clients.sync()),
    vscode.workspace.onDidChangeConfiguration(async (event) => {
      if (!event.affectsConfiguration("mdagile.serverPath")) {
        return;
      }
      const choice = await vscode.window.showInformationMessage(
        "mdagile.serverPath changed. Restart the language server to use it?",
        "Restart",
      );
      if (choice === "Restart") {
        await restart();
      }
    }),
    ...registerJumpCommands(clients, output),
    ...registerJumpUi(context),
    vscode.commands.registerCommand("mdagile.restartServer", restart),
    vscode.commands.registerCommand("mdagile.showServerLog", () =>
      output.show(true),
    ),
  );

  await clients.sync();
}

export async function deactivate(): Promise<void> {
  await manager?.shutdown();
}
