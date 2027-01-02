import * as assert from "assert";
import * as vscode from "vscode";
import { ClientManager } from "../../src/clients";
import { jumpUntilCursorAt, waitFor, workspaceFile } from "./helpers";

suite("single workspace folder", () => {
  suite("invalid task file", () => {
    teardown(async () => {
      await vscode.commands.executeCommand("workbench.action.closeAllEditors");
      await vscode.workspace.fs.delete(workspaceFile(0, "invalid.agile.md"), {
        useTrash: false,
      });
    });

    test("shows a diagnostic for an invalid task", async () => {
      // Arrange
      // Written at test time: a committed invalid task file would fail
      // `agile check` of the repository.
      const uri = workspaceFile(0, "invalid.agile.md");
      const fileContent = "- [X] task with an uppercase box\n";
      await vscode.workspace.fs.writeFile(uri, Buffer.from(fileContent));

      // Act
      await vscode.window.showTextDocument(uri);

      // Assert
      const diagnostics = await waitFor("a diagnostic", () => {
        const found = vscode.languages.getDiagnostics(uri);
        return found.length > 0 ? found : undefined;
      });
      assert.strictEqual(diagnostics[0].range.start.line, 0);
    });
  });

  test("nextOpen jumps to the next open task", async () => {
    // Arrange
    const uri = workspaceFile(0, "jump.agile.md");

    // Act + Assert
    const line = await jumpUntilCursorAt("mdagile.jump.nextOpen", uri, 0, 1);
    assert.strictEqual(line, 1);
  });

  test("a missing language server does not block client synchronization", async function () {
    this.timeout(5_000);
    const configuration = vscode.workspace.getConfiguration("mdagile");
    const previousPath =
      configuration.inspect<string>("serverPath")?.globalValue;
    const uri = workspaceFile(0, "jump.agile.md");
    const output = vscode.window.createOutputChannel("mdagile startup test", {
      log: true,
    });
    const clients = new ClientManager(output);
    await configuration.update(
      "serverPath",
      workspaceFile(0, "missing-agilels").fsPath,
      vscode.ConfigurationTarget.Global,
    );

    try {
      await clients.sync();

      assert.strictEqual(clients.clientFor(uri), undefined);
    } finally {
      await configuration.update(
        "serverPath",
        previousPath,
        vscode.ConfigurationTarget.Global,
      );
      await clients.shutdown();
      output.dispose();
    }
  });
});
