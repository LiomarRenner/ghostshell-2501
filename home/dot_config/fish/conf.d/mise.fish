# mise: per-project tool versions (installed by the rn-dev profile)
if status is-interactive; and type -q mise
    mise activate fish | source
end
