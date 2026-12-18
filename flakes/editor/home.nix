{
  config,
  lib,
  pkgs,
  options,
  ...
}:
let
  integrated = options ? sauce.tools;
  cfg = config.sauce or { };
  desktop = (cfg.machineRole or null) != "server";
  has = name: builtins.elem name (cfg.tools or [ ]);
  enabled = !integrated || (cfg.enable && has "nvim");
  logHighlight = pkgs.vimUtils.buildVimPlugin {
    pname = "log-highlight.nvim";
    version = "2026-10-29";
    src = pkgs.fetchFromGitHub {
      owner = "fei6409";
      repo = "log-highlight.nvim";
      rev = "b2e00cfd41ca94338265a595f3f3f423d9f9322e";
      hash = "sha256-nkExBiot2Z0JaBuzympYCWUX+493jRTFhgwJ6AZiNSo=";
    };
  };
  servers = [
    "lua_ls"
    "bashls"
    "jsonls"
    "yamlls"
    "taplo"
    "marksman"
    "clangd"
  ]
  ++ lib.optional (has "go") "gopls"
  ++ lib.optionals (has "pyenv" || has "poetry") [
    "pyright"
    "ruff"
  ]
  ++ lib.optional (has "nvm") "ts_ls"
  ++ lib.optional (has "dotnet") "omnisharp"
  ++ lib.optional (has "rustup") "rust_analyzer"
  ++ lib.optional (desktop && builtins.elem "docker" (cfg.guiApps or [ ])) "dockerls";
in
{
  config = lib.mkIf enabled {
    programs.neovim = {
      enable = true;
      package = lib.mkDefault (cfg.packageOverrides.nvim or pkgs.neovim-unwrapped);
      defaultEditor = lib.mkDefault true;
      withPython3 = true;
      withNodeJs = true;
      withRuby = false;
      initLua = builtins.readFile ./config/init.lua;
      extraPackages =
        with pkgs;
        [
          lua-language-server
          bash-language-server
          vscode-langservers-extracted
          yaml-language-server
          taplo
          marksman
          clang-tools
        ]
        ++ lib.optionals (has "go") [ gopls ]
        ++ lib.optionals (has "pyenv" || has "poetry") [
          pyright
          ruff
        ]
        ++ lib.optionals (has "nvm") [ typescript-language-server ]
        ++ lib.optionals (has "dotnet") [ omnisharp-roslyn ]
        ++ lib.optionals (has "rustup") [ rust-analyzer ]
        ++ lib.optional (!integrated) git
        ++ lib.optionals (desktop && builtins.elem "docker" (cfg.guiApps or [ ])) [
          dockerfile-language-server
        ];
      plugins = with pkgs.vimPlugins; [
        nvim-cmp
        cmp-nvim-lsp
        cmp-buffer
        cmp-path
        luasnip
        cmp_luasnip
        gitsigns-nvim
        diffview-nvim
        plenary-nvim
        logHighlight
        nvim-lspconfig
        nvim-treesitter.withAllGrammars
      ];
    };
    xdg.configFile."nvim/lua" = {
      source = ./config/lua;
      recursive = true;
    };
    xdg.configFile."nvim/colors" = {
      source = ./config/colors;
      recursive = true;
    };
    xdg.configFile."nvim/lua/sauce/generated.lua".text = ''
      return { servers = ${lib.generators.toLua { } servers}, parsers = {} }
    '';
  };
}
