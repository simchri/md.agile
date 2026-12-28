import * as vscode from "vscode";
import { JUMP_COMMANDS } from "./jumpCommands";

export const PICK_COMMAND = "mdagile.jump.pick";

const TASK_FILE_GLOB = "**/*.agile.md";

async function pickJump(): Promise<void> {
  const choice = await vscode.window.showQuickPick(
    JUMP_COMMANDS.map((command) => ({
      label: command.label,
      command: command.id,
    })),
    { placeHolder: "Jump to task" },
  );
  if (choice !== undefined) {
    await vscode.commands.executeCommand(choice.command);
  }
}

// One lens at the top of each task file; a lens per task would be noisy.
class JumpCodeLensProvider implements vscode.CodeLensProvider {
  private readonly changed = new vscode.EventEmitter<void>();
  readonly onDidChangeCodeLenses = this.changed.event;

  refresh(): void {
    this.changed.fire();
  }

  provideCodeLenses(): vscode.CodeLens[] {
    const enabled = vscode.workspace
      .getConfiguration("mdagile")
      .get<boolean>("codeLens.enabled", true);
    if (!enabled) {
      return [];
    }
    return [
      new vscode.CodeLens(new vscode.Range(0, 0, 0, 0), {
        title: "$(arrow-right) Jump to task...",
        command: PICK_COMMAND,
      }),
    ];
  }

  dispose(): void {
    this.changed.dispose();
  }
}

// Status bar entry and CodeLens, both opening the jump quick pick.
export function registerJumpUi(): vscode.Disposable[] {
  const item = vscode.window.createStatusBarItem(
    vscode.StatusBarAlignment.Left,
    0,
  );
  item.text = "$(arrow-right) mdagile: Jump to task";
  item.tooltip = "Jump to a task (highest priority, next, previous, mine)";
  item.command = PICK_COMMAND;

  const updateVisibility = (editor: vscode.TextEditor | undefined): void => {
    if (editor?.document.fileName.endsWith(".agile.md") === true) {
      item.show();
    } else {
      item.hide();
    }
  };
  updateVisibility(vscode.window.activeTextEditor);

  const lenses = new JumpCodeLensProvider();
  return [
    item,
    lenses,
    vscode.window.onDidChangeActiveTextEditor(updateVisibility),
    vscode.workspace.onDidChangeConfiguration((event) => {
      if (event.affectsConfiguration("mdagile.codeLens.enabled")) {
        lenses.refresh();
      }
    }),
    vscode.languages.registerCodeLensProvider(
      { pattern: TASK_FILE_GLOB },
      lenses,
    ),
    vscode.commands.registerCommand(PICK_COMMAND, pickJump),
  ];
}
