function enable_pyenv
  command -q pyenv; and pyenv init - | source
end
