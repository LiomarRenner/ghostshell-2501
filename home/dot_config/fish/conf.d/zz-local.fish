# Personal overrides: ~/.config/fish/local.fish is never managed; it loads last.
if test -f $__fish_config_dir/local.fish
    source $__fish_config_dir/local.fish
end
