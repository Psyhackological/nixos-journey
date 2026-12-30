let
  nord = {
    background = "#2e3440";
    foreground = "#d8dee9";
    normal = {
      black = "#3b4252";
      red = "#bf616a";
      green = "#a3be8c";
      yellow = "#ebcb8b";
      blue = "#81a1c1";
      magenta = "#b48ead";
      cyan = "#88c0d0";
      white = "#e5e9f0";
    };
  };
in
{
  programs = {
    fish.enable = true;
    starship.enable = true;
    zoxide.enable = true;
    carapace.enable = true;

    atuin = {
      enable = true;
      # Keep Fish's history navigation on Up and use Ctrl+R for Atuin.
      flags = [ "--disable-up-arrow" ];
      settings = {
        search_mode = "fuzzy";
        filter_mode = "global";
      };
    };

    zellij = {
      enable = true;
      enableFishIntegration = true;
      settings = {
        keybinds._props.preset = "default";
        default_layout = "default";
        simplified_ui = true;
        theme = "nord";
        themes.nord = nord.normal // {
          fg = nord.foreground;
          bg = nord.background;
          orange = "#d08770";
        };
      };
    };

    alacritty = {
      enable = true;
      settings = {
        env.TERM = "xterm-256color";
        window = {
          padding = {
            x = 2;
            y = 2;
          };
          dynamic_padding = true;
          decorations = "Full";
          startup_mode = "Maximized";
        };
        font = {
          normal.family = "JetBrainsMono Nerd Font";
          size = 13;
          offset.y = 2;
        };
        colors = {
          primary = {
            inherit (nord) background foreground;
            dim_foreground = "#a5abb6";
          };
          inherit (nord) normal;
          bright = nord.normal // {
            black = "#4c566a";
            cyan = "#8fbcbb";
            white = "#eceff4";
          };
          dim = {
            black = "#373e4d";
            red = "#94545d";
            green = "#809575";
            yellow = "#b29e75";
            blue = "#68809a";
            magenta = "#8c738c";
            cyan = "#6d96a5";
            white = "#aeb3bb";
          };
          cursor = {
            cursor = nord.foreground;
            text = nord.background;
          };
          vi_mode_cursor = {
            cursor = nord.foreground;
            text = nord.background;
          };
          footer_bar = { inherit (nord) background foreground; };
          selection = {
            background = "#4c566a";
            text = "CellForeground";
          };
          search = {
            matches = {
              background = nord.normal.cyan;
              foreground = "CellBackground";
            };
            focused_match = {
              background = nord.normal.green;
              foreground = nord.background;
            };
          };
          hints = {
            start = {
              background = nord.normal.yellow;
              foreground = nord.background;
            };
            end = {
              background = nord.foreground;
              foreground = nord.background;
            };
          };
        };
        cursor = {
          blink_interval = 500;
          style = {
            shape = "Beam";
            blinking = "On";
          };
        };
        selection.save_to_clipboard = true;
        keyboard.bindings = [
          {
            key = "N";
            mods = "Control|Shift";
            action = "CreateNewWindow";
          }
        ];
        mouse.bindings = [
          {
            mouse = "Right";
            mods = "Control";
            action = "Paste";
          }
        ];
      };
    };
  };
}
