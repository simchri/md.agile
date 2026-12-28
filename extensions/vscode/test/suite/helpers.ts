import * as vscode from "vscode";

export async function waitFor<T>(
  description: string,
  probe: () => T | undefined | Promise<T | undefined>,
  timeoutMs = 30_000,
): Promise<T> {
  const deadline = Date.now() + timeoutMs;
  for (;;) {
    const value = await probe();
    if (value !== undefined) {
      return value;
    }
    if (Date.now() > deadline) {
      throw new Error(`Timed out waiting for: ${description}`);
    }
    await new Promise((resolve) => setTimeout(resolve, 100));
  }
}

export function workspaceFile(folderIndex: number, name: string): vscode.Uri {
  const folder = vscode.workspace.workspaceFolders?.[folderIndex];
  if (folder === undefined) {
    throw new Error(`No workspace folder #${folderIndex}`);
  }
  return vscode.Uri.joinPath(folder.uri, name);
}

export async function openAt(
  uri: vscode.Uri,
  line: number,
): Promise<vscode.TextEditor> {
  const editor = await vscode.window.showTextDocument(uri);
  const position = new vscode.Position(line, 0);
  editor.selection = new vscode.Selection(position, position);
  return editor;
}

// Retries the command until the language server is up (the first attempt
// right after activation may find no running client).
export async function jumpUntilCursorAt(
  command: string,
  uri: vscode.Uri,
  startLine: number,
  expectedLine: number,
): Promise<number> {
  return waitFor(
    `${command} to move the cursor in ${uri.path} to line ${expectedLine}`,
    async () => {
      await openAt(uri, startLine);
      await vscode.commands.executeCommand(command);
      const line = vscode.window.activeTextEditor?.selection.active.line;
      return line === expectedLine ? line : undefined;
    },
  );
}
