# HCI report (2026-12-10)
Framework: `docs/HCI_GUIDELINES.md` (Nielsen, Shneiderman, Fitts, Hick, Gestalt).
- **Visibility of status:** loading spinners, toasts above the tab bar, upload progress bar with percentage, offline banner, badges for unread messages/notifications, verification status chips.
- **Match with the real world / bilingual:** Arabic-first copy, RTL mirroring incl. hard shadows and directional icons; server errors mapped to plain bilingual messages.
- **User control & freedom:** Back button on every screen with sensible fallbacks; cancel upload; withdraw application; cancel verification/review requests; undo like/save/repost; unsaved-changes guard.
- **Error prevention:** confirmations for destructive actions; client validation + server enforcement; disabled publish for unverified companies with explanation.
- **Recognition over recall:** persistent navigation (bottom bar / side nav), labelled icons, chips for filters.
- **Fitts / touch:** all controls ≥44 px (automated check on 264 views).
- **Hick / progressive disclosure:** forms open on demand (save dialog, verification form, suggestion form); admin tabs only for granted permissions.
- **Consistency:** single design system ("WAHAJ Bold": navy primary, burgundy secondary), shared components (cards, chips, segmented tabs).
Open: moderated usability sessions with real users have not been run.
