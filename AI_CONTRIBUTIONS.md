# AI contribution disclosure

## Policy

Adopted 2026-12-14, following Dani Rodrik, "How to Stop the AI Rot",
Project Syndicate, 8 Dec 2026. Rodrik argues that work done with AI should
state how much the AI contributed, so that human expertise stays visible and
worth building. The statement should be split by role and say what the human
did, not only what the AI did. This repository applies that to code changes.
The same policy is in DIIGsql/AI_CONTRIBUTIONS.md.

1. **Disclose by default.** Every commit that includes AI-written or
   AI-suggested changes says so, whoever makes the commit. That includes
   commits by a person, and IDE auto-stash commits, that bundle in AI edits.
2. **Split by role.** The disclosure says who did each part:
   - **Conception**: deciding what to change and why
   - **Analysis**: diagnosing problems, comparing versions, reading data
   - **Code**: writing the R or SQL
   - **Documentation**: comments, Rmd text and commit messages
   - **Verification**: running the code and checking results
3. **Credit the AI as co-author** with a `Co-Authored-By:` trailer when it
   wrote a distinct part of the change.
4. **State the human part too**, including review, testing and decisions,
   so the record shows the person's own contribution.
5. **Be honest about verification.** Say what was actually run and what was
   only reviewed.

### Commit message trailers

Put these at the end of the commit message, with no blank lines between
them:

```
AI-Contribution: none | minor | substantial | majority
AI-Roles: analysis, code, documentation
Human-Roles: conception, review, verification
Verified: <what was run, or "not run">
Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>
```

Use `AI-Contribution: none` only to say so explicitly; leaving the trailers
off means the commit makes no claim either way.

### Earlier commits

Commits made before this policy are not rewritten, since that would change
hashes that are already pushed. Instead they are recorded in the table
below and annotated with `git notes`, which `git log` shows under each
commit. The notes are stored locally. Run `git push origin refs/notes/commits`
to share them.

## Record of earlier work (retroactive)

The AI roles below come from the Claude Code session that started
2026-11-29 (session 5a4de411). That session covered work in this repository
and in DIIGsql. Commits it doesn't cover are marked "not recorded". Only
the owner can say what was done with AI in those. Commits that only add
files under `output/` hold SQL Server run logs and are left out.

| Commit | Date | Change | AI level | Human roles | AI roles | Verification |
|---|---|---|---|---|---|---|
| 6fe3410 | 2026-11-29 | Vendor automated updates and Claude changes to the Postgres import | substantial (split not recorded) | conception, vendor updates, commit | code (Postgres import changes) | Human: ran |
| 520c370 | 2026-11-29 | Keep times on date-time columns in the Postgres transfer | majority | conception (reported the problem), review | analysis, code, commit message | Human: ran |
| ba089dd | 2026-11-29 | Edits on top of Claude's revision | minor | code, conception, commit | earlier revision the edits build on | Human: ran |
| 4ba6a85, 5798ed3, e3f04b5, c237d2a, 160b8cf, b348cb1, 558fb07, 69d9d8b | 2026-11-29 to 2026-12-09 | Owner's own edits: tuning, labeling, helper-table download, new fields, column size, documentation | not recorded | — | — | — |
| b234943 | 2026-11-30 | updated_at-based quick sync and FindMissedRows chunk | majority | conception (asked for faster sync), review | analysis, code, commit message | Human: ran |
| bffeddb | 2026-12-04 | Fixed CTU date-time text and query syntax | majority | reported the error | analysis, code, commit message | Human: ran |
| 7372ceb | 2026-12-05 | Compare CTU dates as text cast in Postgres | majority | reported the error | analysis (microsecond shift), code, commit message | Human: ran |
| 73fb498 | 2026-12-05 | Check CTU dates before upload; convert in Postgres | majority | conception, review | code, commit message | Human: ran |
| 927143a | 2026-12-06 | Raise work_mem for the staging pass | majority | reported the 24-hour run | analysis (temporary-file spill), code, commit message | Human: ran |
| bb7792b, 4e22554 | 2026-12-07 | Download and upload rows with no fiscal year | majority | conception, review | code, commit message | Human: ran |
| 81c81ef | 2026-12-07 | Restored the column check before upload | majority | review | code (re-added lost code), commit message | Human: ran |
| c8737b0 | 2026-12-09 | IDE auto-stash commit. Holds scripts/FPDS_column_sync.R and Rmd edits. | majority for FPDS_column_sync.R | conception (asked for a column-sync tool) | code, documentation | not recorded |
| 733b1f1 | 2026-12-11 | IDE auto-stash commit. Holds Rmd edits, including clearing the unmatched-key table before the deleted-row upload. | substantial (split not recorded) | conception (reported the repeated CTU), run outputs | analysis (cause of the repeat), code | Human: ran |
| 38c292a | 2026-12-16 | Removed the dead TransfrFromPostgres gap-fill chunk, the ETL.detached_award_proc_unique_csis key-list row and its table definition | majority | conception (suspected it was unused), decision to remove | analysis (searched both repos), code (removals) | AI: repo search only |
| uncommitted | 2026-12-16 | scripts/Postgres_updated_at_sweep.Rmd: builds helper.updated_at_sweep in Postgres, uploads same-day rows to ETL.postgres_updated_at_backfill in resumable chunks, stages later-day rows in helper.rows_to_sync for the regular download | majority | conception, the same-day rule | analysis, design, code, documentation | AI: text checks only; not yet run |
| uncommitted | 2026-12-17 | Postgres_updated_at_sweep.Rmd: SampleRecheck (10,000 random recheck rows per updated_at group) and UploadSample (full rows to ETL.updated_at_sample using the regular upload's conversions) | majority | conception, supplied the counts and updated_at dates | analysis, design, code, documentation | AI: text checks only; not yet run |
| uncommitted | 2026-12-17 | Postgres_updated_at_sweep.Rmd UploadSample: column-name check before dbAppendTable, after Greg hit "Invalid Descriptor Index" | majority | reported the error | diagnosis, code | AI: text checks only; cause not yet confirmed |
| uncommitted | 2026-12-17 | Transfer_Postgres.Rmd labels staged rows correction_delete_ind 'I' (new CTU) or 'C' (correction); the sweep's recheck staging labels 'C'; ETL_Postgres_sizetype.csv row added | majority | conception (asked for the labels) | code, documentation | AI: text checks only; not yet run |

### Analysis without code changes

- Msg 8649 error explanation and the upload speed summary (rows per minute
  by fiscal year). AI: analysis and writing. Human: supplied the run logs
  and questions.
- The AI also wrote the upload resume logic in Transfer_Postgres.Rmd. It is
  in one of the commits above, but this record doesn't show which one.
