# clear
alias c="clear"

# safe rm
alias rm="command rm -irv"

# config
alias zshconfig="nvim ~/.zshrc"

# navigation
alias ..='cd ..'
alias ...='cd ../..'
alias ....='cd ../../..'

# eza (ls replacement)
alias ls='eza --group-directories-first'
alias ll='eza -la --git --group-directories-first'
alias la='eza -a --group-directories-first'
alias lt='eza --tree --level=2 --group-directories-first'
alias llt='eza -la --tree --level=2 --git --group-directories-first'

# fzf file picker with a bat preview
alias ff="fzf --preview 'bat --color=always --style=numbers {}'"

# projects
alias dev="cd ~/development"

# point gpg-agent at the inserted yubikey after swapping cards
alias switch-yubikey="gpg-connect-agent 'scd serialno' 'learn --force' /bye"
