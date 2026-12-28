// The `mdagile.jump.*` commands of the server (JUMP_COMMANDS in
// crates/cli/src/lsp/mod.rs). The titles and default keybindings are in
// package.json.
export interface JumpCommand {
  id: string;
  // Shown in the quick pick; matches the command title in package.json.
  label: string;
  // The `next*`/`previous*` commands need the cursor line as second argument.
  takesLine: boolean;
  notFoundMessage: string;
}

const NO_OPEN_TASK = "No open task found.";
const NO_MY_TASK =
  "No open task for you found. Which tasks are yours depends on your git identity and mdagile.toml.";

export const JUMP_COMMANDS: readonly JumpCommand[] = [
  {
    id: "mdagile.jump.highestPriorityOpen",
    label: "Highest-Priority Open Task",
    takesLine: false,
    notFoundMessage: NO_OPEN_TASK,
  },
  {
    id: "mdagile.jump.highestPriorityMy",
    label: "My Highest-Priority Open Task",
    takesLine: false,
    notFoundMessage: NO_MY_TASK,
  },
  {
    id: "mdagile.jump.nextOpen",
    label: "Next Open Task",
    takesLine: true,
    notFoundMessage: NO_OPEN_TASK,
  },
  {
    id: "mdagile.jump.previousOpen",
    label: "Previous Open Task",
    takesLine: true,
    notFoundMessage: NO_OPEN_TASK,
  },
  {
    id: "mdagile.jump.nextMy",
    label: "My Next Open Task",
    takesLine: true,
    notFoundMessage: NO_MY_TASK,
  },
  {
    id: "mdagile.jump.previousMy",
    label: "My Previous Open Task",
    takesLine: true,
    notFoundMessage: NO_MY_TASK,
  },
];

// Version handshake: rather than comparing version numbers, check that the
// server provides what this extension relies on. An outdated `agilels` lacks
// some of the commands.
export function missingServerCommands(
  advertised: readonly string[] | undefined,
): string[] {
  const available = new Set(advertised ?? []);
  return JUMP_COMMANDS.map((command) => command.id).filter(
    (id) => !available.has(id),
  );
}
