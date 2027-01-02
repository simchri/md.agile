import * as assert from "assert";
import { networkInterfaces } from "node:os";
import * as vscode from "vscode";
import { jumpUntilCursorAt, waitFor, workspaceFile } from "./helpers";

suite("single workspace folder", () => {
  test("AI features are disabled in the test instance", () => {
    assert.strictEqual(
      vscode.workspace.getConfiguration("chat").get("disableAIFeatures"),
      true,
    );
  });

  test("the test container has no external network interface", () => {
    const interfaces = Object.values(networkInterfaces()).flat();

    assert.ok(
      interfaces.every((address) => address?.internal),
      "Integration tests must run with only loopback networking",
    );
  });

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
});
