// The `mdagile.jump.*` commands the server must advertise in its
// `executeCommandProvider` (see JUMP_COMMANDS in crates/cli/src/lsp/mod.rs).
export const SERVER_JUMP_COMMANDS: readonly string[] = [
  "mdagile.jump.highestPriorityOpen",
  "mdagile.jump.highestPriorityMy",
  "mdagile.jump.nextOpen",
  "mdagile.jump.previousOpen",
  "mdagile.jump.nextMy",
  "mdagile.jump.previousMy",
];

// Version handshake: rather than comparing version numbers, check that the
// server provides what this extension relies on. An outdated `agilels` lacks
// some of the commands.
export function missingServerCommands(
  advertised: readonly string[] | undefined,
): string[] {
  const available = new Set(advertised ?? []);
  return SERVER_JUMP_COMMANDS.filter((command) => !available.has(command));
}
