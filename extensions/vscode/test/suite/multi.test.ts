import * as assert from "assert";
import * as vscode from "vscode";
import { jumpUntilCursorAt, workspaceFile } from "./helpers";

// Regression: the language client library registers every server command as
// a VS Code command; with two clients the second registration clashed
// ("command already exists"), so the second folder never got a working server.
suite("two workspace folders", () => {
  test("two folders are open", () => {
    // Assert
    assert.strictEqual(vscode.workspace.workspaceFolders?.length, 2);
  });

  test("jump works in the first folder", async () => {
    // Arrange
    const uri = workspaceFile(0, "tasks.agile.md");

    // Act + Assert
    const line = await jumpUntilCursorAt("mdagile.jump.nextOpen", uri, 0, 1);
    assert.strictEqual(line, 1);
  });

  test("jump works in the second folder", async () => {
    // Arrange
    const uri = workspaceFile(1, "tasks.agile.md");

    // Act + Assert
    const line = await jumpUntilCursorAt("mdagile.jump.nextOpen", uri, 0, 1);
    assert.strictEqual(line, 1);
  });
});
