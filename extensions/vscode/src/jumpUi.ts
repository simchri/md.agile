import * as vscode from "vscode";
import { JUMP_COMMANDS } from "./jumpCommands";

export const PICK_COMMAND = "mdagile.jump.pick";

const TASK_FILE_GLOB = "**/*.agile.md";

interface PackagedKeybinding {
  command: string;
  key: string;
}

// VS Code has no API to look up the keybinding of a command, so this shows
// the defaults from package.json unless overridden by `mdagile.jump.keyLabels`.
function defaultKeys(context: vscode.ExtensionContext): Map<string, string> {
  const packaged = (
    context.extension.packageJSON as {
      contributes?: { keybindings?: PackagedKeybinding[] };
    }
  ).contributes?.keybindings;
  const keys = new Map<string, string>();
  for (const { command, key } of packaged ?? []) {
    const pretty = key
      .split(" ")
      .map((chord) =>
        chord
          .split("+")
          .map((part) => part.charAt(0).toUpperCase() + part.slice(1))
          .join("+"),
      )
      .join(" ");
    keys.set(command, pretty);
  }
  return keys;
}

async function pickJump(keys: Map<string, string>): Promise<void> {
  // `mdagile.jump.keyLabels` lets users show their own keybindings.
  const labels = vscode.workspace
    .getConfiguration("mdagile")
    .get<Record<string, string>>("jump.keyLabels", {});
  const choice = await vscode.window.showQuickPick(
    JUMP_COMMANDS.map((command) => ({
      label: command.label,
      description: labels[command.id] ?? keys.get(command.id),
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
export function registerJumpUi(
  context: vscode.ExtensionContext,
): vscode.Disposable[] {
  const keys = defaultKeys(context);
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
    vscode.commands.registerCommand(PICK_COMMAND, () => pickJump(keys)),
  ];
}
