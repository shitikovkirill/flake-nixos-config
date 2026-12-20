{
  programs.bash.shellAliases = {
    clear_trash = "sudo rm -rf $HOME/.local/share/Trash";
    clear_dns = "sudo nscd -i hosts";
    fix_own = "sudo chown -R $(id -un):$(id -gn)";
    find_from_current_folder = "grep -rni $(pwd) -e ";
    check_calendar = "systemd-analyze calendar";
    file_size = "du --apparent-size --block-size=1 -h ";
    folder_size = "du -h --max-depth=1 | sort -hr";
  };

  environment.interactiveShellInit = ''
    bigfiles() {
      local ext="''${1#.}"
      local min="$2"
      shift 2 2>/dev/null

      if [[ -z "$ext" || -z "$min" ]]; then
        echo "Usage: bigfiles <extension> <min_lines> [exclude_dir ...]" >&2
        return 1
      fi

      local find_args=(. -type f -iname "*.$ext")
      local dir
      for dir in "$@"; do
        find_args+=(-not -path "*/$dir/*")
      done

      find "''${find_args[@]}" -print0 \
        | xargs -0 -r wc -l \
        | grep -v ' total$' \
        | awk -v min="$min" '$1 > min' \
        | sort -rn
    }
  '';
}
