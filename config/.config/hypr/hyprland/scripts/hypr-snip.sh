#!/usr/bin/env fish

# Carrega as variáveis do ambiente se existir
if test -f ~/Lab/env.fish
    source ~/Lab/env.fish
end

set mode $argv[1]

# Gera o nome do arquivo
set filename (date "+%Y%m%d-%H:%M:%S").png

# Decide o output
if test -n "$boxpwd" -a -d "$boxpwd"
    # Cria a pasta screenshots se não existir
    mkdir -p "$boxpwd/screenshots"
    set output_filename "$boxpwd/screenshots/satty-$filename"
else
    # Cria a pasta Screenshots se não existir
    mkdir -p "$HOME/Pictures/Screenshots"
    set output_filename "$HOME/Pictures/Screenshots/satty-$filename"
end

set satty_args \
    --initial-tool rectangle \
    --copy-command wl-copy \
    --output-filename "$output_filename" \
    --actions-on-enter save-to-clipboard \
    --actions-on-escape exit \
    --early-exit

if test "$mode" = "--copy"
    grimblast --freeze save area - | wl-copy
    set action (notify-send \
        --app-name="Screen snip" \
        --icon="image-x-generic" \
        --urgency=normal \
        --transient \
        --expire-time=12000 \
        --action="edit=Open editor" \
        "Screen snip copied to clipboard" \
        "Click to open the editor")
    if test "$action" = "edit"
        satty $satty_args --from-clipboard
    end
else
    grimblast --freeze save area - | satty $satty_args --filename -
end
