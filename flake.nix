{
  description = "Chenfei nix-darwin system flake";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    home-manager = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-homebrew.url = "github:zhaofengli/nix-homebrew";
    agenix = {
      url = "github:ryantm/agenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    catppuccin = {
      url = "github:catppuccin/nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Temporary workaround: nix-homebrew pins brew 7.0.11, which lacks
    # manifest_sha256 support required by newer homebrew-core formulae.
    # Remove this input and the package override in darwinModules/homebrew.nix
    # once the locked nix-homebrew provides a compatible brew by default.
    homebrew-brew = {
      url = "github:Homebrew/brew/7.0.15";
      flake = false;
    };
    # Optional: Declarative tap management
    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };
    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };
    homebrew-extras = {
      url = "github:brewforge/homebrew-extras";
      flake = false;
    };
    im-select = {
      url = "github:daipeihust/homebrew-tap";
      flake = false;
    };
    bun = {
      url = "github:oven-sh/homebrew-bun";
      flake = false;
    };
    thaw-tap = {
      url = "github:thaw-app/homebrew-tap";
      flake = false;
    };
    k06a-tap = {
      url = "github:k06a/homebrew-tap";
      flake = false;
    };
    dicklesworthstone-tap = {
      url = "github:Dicklesworthstone/homebrew-tap";
      flake = false;
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      nix-darwin,
      home-manager,
      ...
    }@inputs:
    let
      user = "yuchenfei";
      email = "11815817+yuchenfei@users.noreply.github.com";
      inherit (self) outputs;
      homebrewModule = { lib, ... }: {
        options.custom.homebrew.brews = lib.mkOption {
          type = lib.types.listOf lib.types.str;
          default = [ ];
          description = "Homebrew formula names to install through nix-darwin.";
        };
      };
    in
    {
      # Build darwin flake using:
      # $ darwin-rebuild build --flake .#MAC-YCF
      darwinConfigurations."MAC-YCF" = nix-darwin.lib.darwinSystem {
        pkgs = import nixpkgs {
          system = "aarch64-darwin";
          config.allowUnfree = true;
        };
        specialArgs = {
          inherit homebrewModule;
          inherit
            inputs
            outputs
            user
            email
            ;
        };
        modules = [
          ./hosts/mac-ycf/configuration.nix
          ./darwinModules
        ];
      };

      homeConfigurations."${user}@ubuntu-ycf" = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
        };
        extraSpecialArgs = {
          inherit
            inputs
            outputs
            user
            email
            ;
        };
        modules = [
          homebrewModule
          ./hosts/ubuntu-ycf/home.nix
        ];
      };

      homeConfigurations."${user}@Voron" = home-manager.lib.homeManagerConfiguration {
        pkgs = import nixpkgs {
          system = "aarch64-linux";
          config.allowUnfree = true;
        };
        extraSpecialArgs = {
          inherit user email;
        };
        modules = [
          homebrewModule
          ./hosts/voron/home.nix
        ];
      };

      formatter = nixpkgs.lib.genAttrs [
        "aarch64-darwin"
        "x86_64-linux"
        "aarch64-linux"
      ] (system: nixpkgs.legacyPackages.${system}.nixfmt-tree);
    };
}
