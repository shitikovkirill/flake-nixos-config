# Development rules

- DRY: don't duplicate config blocks across hosts/modules. When the same
  option set is needed in more than one place, factor it into a shared
  module (e.g. under `server/`, `profiles/`, `system/`) and import it,
  rather than copy-pasting.
