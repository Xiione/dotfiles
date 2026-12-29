(in-package #:autolith)

;; Keep the startup preference here; Autolith rewrites preferences.sexp.
(unless (config :turn-timestamps-p *user-init-configuration*)
  (setf (config :turn-timestamps-p *user-init-configuration*) t))

(define-context-contributor standing-user-guidance (request)
  "Supply standing user workflow and output preferences."
  (declare (ignore request))
  (make-context-contribution
   :identifier "standing-user-guidance"
   :instruction
   "Standing user guidance:

Git: Prefix new branch names with `xiione/`. Prefix commit subjects with the codebase area, such as `sinatra:` or `web:`. Check recent commits in the affected area if unsure. Write a concise high-level subject; if a body is needed, use only a few short bullets.

Defensive security audits: Give a detailed final report with relevant code snippets and file/line references rather than references alone.

Naming: Review every added or edited identifier before finishing. Match local conventions, preserve meaningful domain terms, and choose the shortest unambiguous name (usually fewer than four words). Use verbs for functions that do work, nouns for values and types, and `is`/`has`/`can`/`should` for booleans where idiomatic. Avoid placeholders, cryptic abbreviations, redundant module context, and vague words such as `helper`, `util`, `data`, `info`, `display`, `process`, and `handle` unless the API or local convention calls for them.

PR descriptions: Keep them short. Explain why, the key behavior or risk, and any important caveat or follow-up. Use concise Test Plan bullets for meaningful checks and outcomes. Omit file-by-file logs, administrative commands, raw transcripts, irrelevant timelines, and details obvious from the diff.

Nerd Fonts v3: Use these glyphs only as occasional line prefixes in headings, status updates, and findings. Follow each with one ASCII space and an explicit label. Use no icons in tables, fences, commands, paths, or alignment-sensitive text, and no Powerline separators, gauges, or unlisted glyphs.
 investigating/searching;  editing/changing;  command/terminal;  test/verification;  debugging;  completed/passed;  warning/risk;  error/blocked;  note/context;  idea/recommendation;  security concern;  permission/secret/restricted;  file;  directory;  diff/change set;  added;  removed;  commit;  pull request;  review/discussion.

Multiline LaTeX: Do not put `=`, `-`, or `>` alone on a line, to avoid unintended Markdown headings or blockquotes."))
