# Path to my custom Jamf-related scripts
jamf_path="$HOME/dev/Jamf/scripts/"

# List all custom aliases/functions with descriptions
aliases() {
  # Manually set array of custom aliases/functions
  local -A cmds=(
    "c"           "Clear the terminal"
    "ll"          "List directory contents (long format)"
    "cll"         "Clear the terminal and then list directory contents (long format)"
    "cdl"         "Change directory and list contents (long format)"
    "bundleid"    "Get the bundle ID of an app from the passed in path"
    "df-update"   "Pull latest dotfiles from GitHub repo and reload the shell"
    "df-reinstal" "Re-run the dotfiles installer with optional flags"
    "df-regen"    "Re-generates the zshrc.generated file based on the zsh template file and reloads the shell"
    "cropVideo"   "Run ffmpeg video cropping script"
    "cdd"         "cd directly into the ~/Downloads/ folder"
    "icloud"      "cd directly into the iCloud Documents folder"
    "installbrew" "Run the brew installation"
    "update-ssh"  "Fetch the current IPv4 from Jamf Pro for the test Mac and update the SSH config with it"
    "aliases"     "Show this list"
  )

  echo ""
  # Iterate over the above array and display it
  for key in "${(@ok)cmds}"; do
    printf " \033[1;36m%-16s\033[0m %s\n" "$key" "$cmds[$key]"
  done
  echo ""
}

alias c="clear"
alias cll="clear;list_directory_contents $@"
alias ll="list_directory_contents"
alias df-update="update_dotfiles"
alias df-reinstall="reinstall_dotfiles"
alias update-ssh="zsh $jamf_path/internal_only/update_ssh_config.sh"
# Regenerate zshrc from template and reload
alias df-regen='sed "s|__DOTFILES_PATH__|$DOTFILES|g" "$DOTFILES/zsh/zshrc" > "$DOTFILES/zsh/zshrc.generated" && exec zsh'
alias cropVideo="bash $HOME/dev/Finn/cropAndConvertVideo.sh"
alias cdd="cd $HOME/Downloads"
alias icloud="cd /Users/martin.cox/Library/Mobile\ Documents/com\~apple\~CloudDocs"
alias installbrew='/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"'
alias jpurl="zsh $jamf_path/internal_only/check_jamfcloud_url.zsh"

# Functions

# List all available hosts from the ~/.ssh/config file
sshhosts() {
  local sshConfig="$HOME/.ssh/config"

  # Output the SSH hosts from the config file
  awk '/^Host [a-zA-Z0-9_\-]*$/ { print $NF }' "${sshConfig}"
}

# Check with a host and ssh into it when it's available
waitssh() {
  # Hostname as it's listed in the ~/.ssh/config file
  local hostName=${1}
  local ipAddress

  # Guard: Drop out if no hostName is provided
  [[ -z ${hostName} ]] && { 
    print -u2 -- "Usage: waitssh <hostName>";
    print -P -- "\n%BAvailable Hosts:%b";
    sshhosts;
    return 1;
   }

  # Get the IP from the ~/.ssh/config file for the provided hostName, but drop out if not found
  ipAddress=$(grep "${hostName}" -A1 "$HOME/.ssh/config" | awk '/HostName/ { print $NF }') || { 
    print -u2 -- "hostName '${hostName}' not found in ~/.ssh/config";
    return 1
  }

  until nc -z -G 2 ${ipAddress} 22 2>/dev/null; do
    print -- "Host: '${ipAddress}' not available..."
    sleep 2
  done

  print -- "✅ Host is online. Connecting now..."
  ssh ${hostName}
}


# Get bundle ID of app from path
bundleid() {
  codesign -dv "$@" 2>&1 | /usr/bin/awk -F'=' '/^Identifier/ { print $2 }'
}

# Change directory and list contents
# Usage: cd [directory]
# If no directory is provided, the default is $HOME
cdl() {
  local target_dir="${1:-$HOME}"

  if builtin cd "$target_dir"; then
    clear
    list_directory_contents
  fi
}

# List the contents of the current directory
# Check if exa is installed, and use it if available,
# otherwise fallback to using ls
list_directory_contents() {
  # If exa is installed, use it
  if command -v eza >/dev/null 2>&1; then
    # List contents using exa
    eza -lha \
      --color=always \
      --group-directories-first \
      --no-filesize \
      --no-time \
      --octal-permissions \
      --no-permissions \
      "$@"
  else
    # List contents using ls
    ls -la --color=always "$@"
  fi
}

# Pull latest dotfiles and reload shell config
update_dotfiles() {
  ( cd "$DOTFILES" && git pull ) && exec zsh
}

reinstall_dotfiles() {
  # Re-run the installer with the same optional flags
  zsh "$DOTFILES/install.sh" "$@"
}
