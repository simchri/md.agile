import * as vscode from "vscode";
import {
  ExecuteCommandRequest,
  LanguageClient,
  type DocumentSelector,
} from "vscode-languageclient/node";
import { missingServerCommands } from "./jumpCommands";

const DEFAULT_SERVER = "agilels";
const INSTALL_GUIDE_URL =
  "https://github.com/simchri/md.agile/blob/main/doc/installation/install.md";
const NO_FOLDER = "";

// Files the server validates: task files, and the config files it tracks
// (CONFIG_FILE_NAMES in crates/cli/src/config/mod.rs), which are not Markdown.
const DOCUMENT_GLOBS = ["**/*.agile.md", "**/mdagile.toml", "**/.mdagile.toml"];

export function serverCommand(): string {
  const configured = vscode.workspace
    .getConfiguration("mdagile")
    .get<string>("serverPath", "")
    .trim();
  return configured === "" ? DEFAULT_SERVER : configured;
}

// A string pattern is used (not a RelativePattern), because the client passes
// the selector to several APIs that only agree on strings. Glob characters in
// the folder path are escaped as `[c]`.
function folderGlob(folder: vscode.WorkspaceFolder, glob: string): string {
  const base = folder.uri.fsPath
    .replace(/\\/g, "/")
    .replace(/[*?[{]/g, (character) => `[${character}]`);
  return `${base}/${glob}`;
}

function documentSelector(
  folder: vscode.WorkspaceFolder | undefined,
): DocumentSelector {
  return DOCUMENT_GLOBS.map((glob) => ({
    scheme: "file",
    pattern: folder === undefined ? glob : folderGlob(folder, glob),
  }));
}

/**
 * One language client (one `agilels` process) per workspace folder, because
 * the server works on a single project root. Without any workspace folder
 * (a single opened file), one client without root is used.
 */
export class ClientManager {
  private readonly clients = new Map<string, LanguageClient>();
  private queue: Promise<void> = Promise.resolve();

  constructor(private readonly output: vscode.LogOutputChannel) {}

  // The running client responsible for the given document, if any.
  clientFor(uri: vscode.Uri): LanguageClient | undefined {
    const folder = vscode.workspace.getWorkspaceFolder(uri);
    const key = folder?.uri.toString() ?? NO_FOLDER;
    const client = this.clients.get(key);
    return client?.isRunning() ? client : undefined;
  }

  // Start/stop clients so that they match the current workspace folders.
  sync(): Promise<void> {
    return this.enqueue(() => this.syncNow());
  }

  restart(): Promise<void> {
    return this.enqueue(async () => {
      await this.stopAll();
      await this.syncNow();
    });
  }

  shutdown(): Promise<void> {
    return this.enqueue(() => this.stopAll());
  }

  // Operations are serialized: folder changes and restarts can overlap.
  private enqueue(operation: () => Promise<void>): Promise<void> {
    const result = this.queue.then(operation);
    this.queue = result.catch(() => undefined);
    return result;
  }

  private async syncNow(): Promise<void> {
    const folders = vscode.workspace.workspaceFolders ?? [];
    const wanted = new Map<string, vscode.WorkspaceFolder | undefined>(
      folders.length === 0
        ? [[NO_FOLDER, undefined]]
        : folders.map((folder) => [folder.uri.toString(), folder]),
    );

    for (const [key, client] of this.clients) {
      if (!wanted.has(key)) {
        this.clients.delete(key);
        await stopQuietly(client);
      }
    }
    for (const [key, folder] of wanted) {
      if (!this.clients.has(key)) {
        const client = await this.startClient(folder);
        if (client !== undefined) {
          this.clients.set(key, client);
        }
      }
    }
  }

  private async stopAll(): Promise<void> {
    const clients = [...this.clients.values()];
    this.clients.clear();
    await Promise.all(clients.map(stopQuietly));
  }

  private async startClient(
    folder: vscode.WorkspaceFolder | undefined,
  ): Promise<LanguageClient | undefined> {
    const command = serverCommand();
    const client = new LanguageClient(
      "mdagile",
      folder === undefined ? "mdagile" : `mdagile (${folder.name})`,
      { command, args: [] },
      {
        documentSelector: documentSelector(folder),
        workspaceFolder: folder,
        outputChannel: this.output,
        traceOutputChannel: this.output,
      },
    );

    // By default the library registers every command the server advertises as
    // a VS Code command of the same name. Ours (src/jump.ts) wrap them, add the
    // arguments and report "no target", and the library's registration would
    // also fail for a second client (multi-root) because the names are taken.
    client.getFeature(ExecuteCommandRequest.method).register = () => {};

    try {
      await client.start();
    } catch (error) {
      await stopQuietly(client);
      await this.reportStartFailure(command, error);
      return undefined;
    }

    this.checkServer(client);
    return client;
  }

  private checkServer(client: LanguageClient): void {
    const info = client.initializeResult?.serverInfo;
    this.output.info(
      `Started ${info?.name ?? "language server"} ${info?.version ?? "(unknown version)"} for ${client.name}`,
    );

    const missing = missingServerCommands(
      client.initializeResult?.capabilities.executeCommandProvider?.commands,
    );
    if (missing.length > 0) {
      const message = `The installed language server (${info?.version ?? "unknown version"}) is too old for this extension: it does not provide ${missing.join(", ")}. Please update mdagile.`;
      this.output.warn(message);
      void this.offerInstallGuide(
        vscode.window.showWarningMessage(message, "Installation Guide"),
      );
    }
  }

  private async reportStartFailure(
    command: string,
    error: unknown,
  ): Promise<void> {
    const reason = error instanceof Error ? error.message : String(error);
    this.output.error(`Could not start "${command}": ${reason}`);
    const message =
      `Could not start the mdagile language server ("${command}"): ${reason}. ` +
      `Make sure agilels is installed and on your PATH. VS Code started from a desktop launcher often does not see your shell's PATH: ` +
      `in that case set "mdagile.serverPath" to the full path of agilels.`;
    await this.offerInstallGuide(
      vscode.window.showErrorMessage(
        message,
        "Open Settings",
        "Installation Guide",
      ),
    );
  }

  private async offerInstallGuide(
    choice: Thenable<string | undefined>,
  ): Promise<void> {
    switch (await choice) {
      case "Installation Guide":
        await vscode.env.openExternal(vscode.Uri.parse(INSTALL_GUIDE_URL));
        break;
      case "Open Settings":
        await vscode.commands.executeCommand(
          "workbench.action.openSettings",
          "mdagile.serverPath",
        );
        break;
    }
  }
}

async function stopQuietly(client: LanguageClient): Promise<void> {
  try {
    await client.dispose();
  } catch {
    // The client may never have finished starting; nothing left to clean up.
  }
}
