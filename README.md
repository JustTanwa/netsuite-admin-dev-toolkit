# NetSuite Admin and Developer Toolkit

A Tampermonkey userscript that adds a keyboard-launched developer console to NetSuite. It includes SuiteQL, a SuiteScript module runner, integration and script execution log viewers, current-record inspection, a Set Preferences field finder, a File Cabinet console, and an AI interface for the SuiteCloud Developer Assistant proxy.

## Install and use

1. Open [netsuite-admin-toolkit.user.js](./netsuite-admin-toolkit.user.js) in Tampermonkey and install it.
2. Log into NetSuite and navigate to a page in your account.
3. Press **Ctrl + /** to open or close the console.
4. Press **Alt + Shift + P** to open the command menu.

Choose **Bottom drawer**, **Left drawer**, **Side-by-side view**, or **Floating window** from the position menu in the console header. The left and side-by-side layouts reserve space for the full-height panel so the NetSuite page reflows instead of sitting underneath it; the tool navigation switches to a vertical icon rail with accessible labels. Side-by-side view docks on the right, and the uncovered page remains interactive. The floating window retains a dimmed backdrop. The selected position is saved with your preferences, and the page's original inline sizing styles are restored when the toolkit closes.

The toolkit saves your last active tool, position, and editor drafts across browser restarts. In the SuiteQL and SuiteScript runners, use the snippet controls to save, load, update, and delete named code snippets. Saved data is scoped to the current NetSuite hostname and shared between tabs running the userscript; saved snippet changes refresh in other open tabs. Use **Toolkit data** in the navigation to export a JSON backup or import one. Import preserves existing snippets, adds the imported ones, and replaces editor drafts, last active tool, and position. Backups contain your saved source code and drafts; do not store credentials or secrets in them. If storage permissions are unavailable, the toolkit reports that and remains usable without persistence.

## Tools

### SuiteQL Runner

Enter a SuiteQL query in the syntax-highlighted editor and select **Run query**, or press **Ctrl + Enter**. Press **Ctrl + Space** to open autocomplete; suggestions also appear as you type. Results are filterable and sortable. The tool displays execution time separately from rendering time.

Autocomplete includes SQL keywords and functions, common SuiteQL tables and fields, and NetSuite's `BUILTIN.*` formulas: `CF`, `CONSOLIDATE`, `CURRENCY`, `CURRENCY_CONVERT`, `DF`, `HIERARCHY`, `MNFILTER`, `NAMED_GROUP`, `PERIOD`, and `RELATIVE_RANGES`. Table names are suggested after `FROM`/`JOIN`; fields are suggested after a recognized table or alias qualifier, such as `customer.`. The bundled schema is a starter catalog, not a complete or account-specific SuiteQL Records Catalog. Custom records and fields, and fields not in the starter catalog, can still be queried manually.

For built-in formula syntax, see Oracle's references for [BUILTIN.CF](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114514.html), [BUILTIN.CONSOLIDATE](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114527.html), [BUILTIN.CURRENCY](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114544.html), [BUILTIN.CURRENCY_CONVERT](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114601.html), [BUILTIN.DF](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114613.html), [BUILTIN.HIERARCHY](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114623.html), [BUILTIN.MNFILTER](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114633.html), [BUILTIN.NAMED_GROUP](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114801.html), [BUILTIN.PERIOD](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114816.html), and [BUILTIN.RELATIVE_RANGES](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_1029114825.html).

The runner loads `N/query` from the current page's global `require()` function, or gets the loader from `/app/center/userprefs.nl` in a hidden same-origin iframe if needed. The iframe is only a loader source; each module is exposed on the page's main window at `NetSuiteModules['N/query']`, `NetSuiteModules['N/search']`, etc. Modules are cached after loading. It prefers `runSuiteQL.promise`. If the loaded module has no Promise API, it reports a warning and calls synchronous `runSuiteQL`, which may briefly block the page. `runSuiteQL` returns at most 5,000 rows; use paged queries for larger results.

### SuiteScript Runner

The editor uses locally bundled CodeMirror with JavaScript syntax highlighting. Enter code and click **Run script**. The runner provides:

- `require(['N/record', 'N/search'], callback)` to load modules using NetSuite's page module loader
- `await getModule('N/query')` as a Promise-based module helper
- Loaded modules are also available on the page as `NetSuiteModules['N/query']`, `NetSuiteModules['N/search']`, etc.
- `console.log`, `console.info`, `console.warn`, `console.error`, `console.debug`, and `log`

Example:

```javascript
const query = await getModule('N/query');
const result = await query.runSuiteQL.promise({
  query: 'SELECT id, entityid FROM customer WHERE ROWNUM <= 10'
});
console.log(result.asMappedResults());
```

Scripts run with your current NetSuite role and may read or change data that role can access. Only run code you understand. The output panel shows console messages, returned values, errors, and runtime.

### Command menu

Press **Alt + Shift + P**, choose a command, then enter an identifier or search term:

- **Open script record** accepts a numeric internal ID or a `customscript_...` script ID. Script IDs are resolved using `N/search` before opening the record.
- **List File Cabinet folder** lists files and subfolders for a numeric folder ID.
- **Find File Cabinet files** searches accessible file names.

### Field Help Enhancements

When a NetSuite field-help dialog displays a custom field ID, the toolkit adds an **Open custom field definition** link to that dialog. It uses a scoped DOM mutation observer to detect help dialogs, then resolves the field's internal ID through the current session's `N/search` module and opens the definition in a new tab. It supports custom transaction body, transaction line, entity, CRM, item, and custom-record fields. Standard fields are left unchanged; field types that are not recognized are not modified.

### File Cabinet Console

The **File Cabinet Console** is available in the toolkit and shares its read-only command handlers with the command palette. Supported commands are `help`, `pwd`, `ls [folder ID]`, `cd <folder ID>`, `find <name>`, and `open <folder ID>`. Folder listings and file searches use SuiteQL through the current session's `N/query` module and show up to 100 results per result type. The root folder (`-63`) is listed using top-level folders (`istoplevel = 'T'`) or folders with no parent. `open` navigates to the corresponding NetSuite File Cabinet folder page. Commands are loaded on demand and remain subject to the active role's permissions. The terminal keeps command history for the current tab; use the up/down arrow keys to recall commands and Tab to complete command names.

### AI Assistant

The AI Assistant calls Oracle's OpenAI-compatible SuiteCloud Developer Assistant proxy. It does not start the CLI or perform OAuth in the browser. Install the latest SuiteCloud CLI for Node.js and use its browser-based account setup to configure the account/auth ID first:

```powershell
suitecloud account:setup
suitecloud proxy:generatekey
```

`account:setup` uses the CLI's browser-based OAuth flow and configures an auth ID. Oracle displays the proxy API key only once; keep it safe. Then start the proxy in a PowerShell terminal from this repository:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\start-suitecloud-proxy.ps1 -AuthId your-auth-id -Port 8383
```

The launcher checks `suitecloud --version` and refuses to start the proxy below version `3.0.0`. If you omit `-AuthId`, it starts Oracle's interactive proxy setup, which prompts for an auth ID and port. The proxy remains active in that terminal until stopped. Enter the generated key in the AI Assistant and save the connection settings, then use **Test connection** to verify the local proxy, key, and model with a short request that is not added to chat. **Probe tool calling** sends a fixed mock tool request and synthetic tool result to check support for structured calls and follow-up messages; it does not access NetSuite data. Probe diagnostics include status, parsed SSE event/field names, finish reason, and tool-call count/name, but never log request headers, keys, prompts, response text, or tool arguments. The default OpenAI-compatible base URL is `http://127.0.0.1:8383/api/internal/devassist` and the default model is `NetSuite`; requests use `POST /chat/completions`. See Oracle's documentation for [proxy:start](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_9101043487.html) and [proxy:generatekey](https://docs.oracle.com/en/cloud/saas/netsuite/ns-online-help/article_26100955155.html).

The userscript sends requests only to `127.0.0.1` or `localhost` and uses Tampermonkey's cross-origin request API. The assistant uses a bounded tool loop with one allowlisted tool, `run_read_only_suiteql`, backed by the current page's authenticated `N/query` module. The tool accepts only one `SELECT` statement and sends at most 100 rows, 30 columns, and 20,000 characters to the model. List queries should include appropriate row limits; aggregate queries should not be limited in a way that changes their results. Each turn allows at most six model rounds and eight tool calls. Tool activity appears in the chat, but intermediate tool messages and results are not persisted; only the user prompt and final answer are saved. Query results are sent to the configured proxy as context. The assistant cannot run scripts or modify NetSuite records. It requests streamed responses and displays SSE text as it arrives; if the proxy returns a regular JSON response, it displays the completed response instead. Prompts are limited to 12,000 characters, the last 20 successful messages are retained for context and persisted per NetSuite hostname, and only one request can run at a time. Requests can be cancelled and time out after 120 seconds. **Clear chat** removes the locally saved conversation. The API key and chat history are stored in Tampermonkey storage, excluded from toolkit exports, and are not kept in an operating-system credential vault. Forget the key in the UI to remove it. Generating a new CLI key revokes the prior one, so avoid regenerating it unnecessarily.

### Integration Logs

The tool loads integration names and IDs from `/app/common/integration/integrapplist.nl` using the active session. Choose SOAP, REST, or RESTlet logs and select an integration from the dropdown. Log rows can be paged, filtered, and sorted; request and response payloads open inline.

RESTlet records are requested from the NetSuite route:

`/app/common/integration/integrapp.nl?id=…&q=restletlogrange&si=…&machine=restletlog&f=T&si_restletlogsortfld=time`

NetSuite's returned log HTML is parsed in the browser, so a change to that page's table markup may require an update.

### Script Logs

The **Script Logs** tool currently attempts to query the `scriptexecutionlog` SuiteQL table through the current session's `N/query` module. This table and its date field have not been verified against a live account. If available, results are filterable and sortable; JSON/CSV downloads include fetched rows, and the details action displays a row as JSON. Permission or schema errors are shown in the tool; it does not install scripts or write to NetSuite.

### Record Inspector

On a saved record form, the **Record Inspector** can show the current record's XML response, load its body fields through `N/currentRecord` and `N/record`, or query field history through SuiteQL's `systemnote` table. History availability depends on the account's SuiteQL support and role permissions; errors are shown rather than treated as empty history. It is read-only, scoped to the current session and record, and does not persist or send record values elsewhere.

### Preference Finder

The **Preference Finder** searches fields on the current **Home → Set Preferences** page by label or field ID. Results are grouped by their NetSuite tab when that relationship is available. Select a result to switch to its tab, scroll to the field, and briefly highlight it. The finder is read-only and does not save preference values. Open the toolkit on another page to see where to use it.

The toolkit header also identifies the current NetSuite hostname. This is intentionally a host indicator, not an automatic Production/Sandbox classifier; hostnames alone are not reliable enough to label an environment.

## Development

The installable userscript is built from `src/main.js`; CodeMirror, its JavaScript and SQL modes, and autocomplete addon are bundled locally, with no runtime CDN dependency. CodeMirror's license is included in [THIRD_PARTY_LICENSES.md](./THIRD_PARTY_LICENSES.md).

```sh
npm install
npm run build
npm run check
```

Tools are registered in `toolRegistry` and share the console shell and filterable/sortable `renderDataTable` component.

## Security and limitations

- The userscript makes no third-party network requests. It uses same-origin NetSuite pages and the current authenticated session.
- AI prompts are sent to the locally running SuiteCloud Developer Assistant proxy and then handled by the configured NetSuite account service.
- The AI Assistant does not start local processes or initiate CLI OAuth; account setup and proxy startup are explicit local CLI steps.
- AI proxy requests are restricted to HTTP loopback hosts; do not configure a non-local proxy.
- SuiteQL and SuiteScript execution are subject to the current role's permissions.
- NetSuite does not guarantee that `require()` or `N/query` is exposed on UI pages or that the preferences page can be embedded. Failure is surfaced to the user.
- Saved search and script navigation uses the current NetSuite account.
- Integration list, RESTlet log structure, and payload routes may vary between NetSuite versions.
