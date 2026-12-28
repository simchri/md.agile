import * as vscode from "vscode";
import { ExecuteCommandRequest } from "vscode-languageclient/node";
import type { ClientManager } from "./clients";
import { JUMP_COMMANDS, type JumpCommand } from "./jumpCommands";

async function runJump(
  manager: ClientManager,
  output: vscode.LogOutputChannel,
  command: JumpCommand,
): Promise<void> {
  const editor = vscode.window.activeTextEditor;
  if (editor === undefined) {
    void vscode.window.showInformationMessage(
      "Open an mdagile task file (*.agile.md) first.",
    );
    return;
  }

  const client = manager.clientFor(editor.document.uri);
  if (client === undefined) {
    void vscode.window.showWarningMessage(
      'The mdagile language server is not running for this file. See "mdagile: Show Server Log".',
    );
    return;
  }

  const args: (string | number)[] = [editor.document.uri.toString()];
  if (command.takesLine) {
    args.push(editor.selection.active.line);
  }

  try {
    // The server moves the cursor itself (window/showDocument) and answers
    // whether it found a target.
    const found: unknown = await client.sendRequest(
      ExecuteCommandRequest.type,
      {
        command: command.id,
        arguments: args,
      },
    );
    if (found === false) {
      void vscode.window.showInformationMessage(command.notFoundMessage);
    }
  } catch (error) {
    const reason = error instanceof Error ? error.message : String(error);
    output.error(`${command.id} failed: ${reason}`);
    void vscode.window.showErrorMessage(
      `mdagile: ${command.id} failed: ${reason}`,
    );
  }
}

export function registerJumpCommands(
  manager: ClientManager,
  output: vscode.LogOutputChannel,
): vscode.Disposable[] {
  return JUMP_COMMANDS.map((command) =>
    vscode.commands.registerCommand(command.id, () =>
      runJump(manager, output, command),
    ),
  );
}
