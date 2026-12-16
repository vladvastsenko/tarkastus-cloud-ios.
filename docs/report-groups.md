# Editable report groups and private backups

In the report archive and combined-report picker, use **All reports** or **Client → Site**.
This is available to Free and Premium and only changes the view. Search still applies.
Reports with no unambiguous directory link remain visible, and changing the combined
picker's grouping does not reset its selected report IDs. Combined generation still
takes reports from the same object. Legacy specialised drafts are not reopened as
new report types by this change.

Premium private backups default to the full archive. Choose a client or a client and
site to export only that group's editable reports and dependencies. An unlinked legacy
report can use an unambiguous directory match, but its stored identifiers are unchanged.
If an inconsistent directory link crosses clients, the scoped exporter rejects it; use
the full backup rather than exporting the other client's directory details. Archived PDFs
(including generated combined reports) have no durable link to draft IDs, so the exporter
does not guess by file name. Retain them using the full backup or the PDF archive.

On-device and file-provider destinations use the system share sheet. To use Google Drive
through Files, its file provider must already be configured on the device. Existing private
Drive sync also supports the same scopes in builds where that route is enabled. Shared
company PDFs and shared folder membership are unchanged, and no new OAuth scope is used.

A full v1–v3 backup preserves the existing replacement/recovery flow. A scoped v4 backup
is an additive import and is intentionally rejected by older readers. Identical IDs and
content can be imported again without duplicates; differing content at the same identifier
or file path stops the whole import. Target settings and unrelated data are not replaced.
