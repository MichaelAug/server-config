{ config, ... }:

let
  sources = resolution: [
    "Bluray-${resolution}"
    "WEBDL-${resolution}"
    "WEBRip-${resolution}"
  ];

  # Group sources so format scores decide between BluRay and WEB encodes.
  profile = name: resolution: minimum: {
    inherit name;
    # Both APIs validate the cutoff even when upgrades are disabled.
    upgrade = {
      allowed = false;
      until_quality = resolution;
      until_score = minimum;
    };
    min_format_score = minimum;
    qualities = [
      {
        name = resolution;
        enabled = true;
        qualities = sources resolution;
      }
    ];
  };

  profiles = [
    (profile "Everyday" "1080p" 0)
    (profile "Cinema" "2160p" 100)
  ];

  # TRaSH uses different IDs for the same formats in Radarr and Sonarr.
  formats =
    ids:
    let
      score = id: everyday: cinema: {
        trash_ids = [ id ];
        assign_scores_to = [
          {
            name = "Everyday";
            score = everyday;
          }
          {
            name = "Cinema";
            score = cinema;
          }
        ];
      };
    in
    [
      (score ids.x265 30 30)
      (score ids.tenBit 20 20)
      (score ids.ddPlus 15 15)
      (score ids.surround51 10 10)
      (score ids.hdr 5 100)
      (score ids.dvWithoutHdr (-10000) (-10000))
      (score ids.disc (-10000) (-10000))
    ];

  sizes =
    resolution: min: preferred: max:
    map (name: {
      inherit
        name
        min
        preferred
        max
        ;
    }) (sources resolution);
in
{
  # The native module writes the resolved API keys to its runtime config.
  systemd.services.recyclarr.serviceConfig = {
    StateDirectoryMode = "0700";
    UMask = "0077";
  };

  services.recyclarr = {
    enable = true;
    configuration = {
      radarr.movies = {
        base_url = "http://127.0.0.1:7878";
        api_key._secret = config.sops.secrets.radarr-api-key.path;
        quality_profiles = profiles;
        quality_definition = {
          type = "movie";
          # MB/min, targeting roughly 6 GB and 16 GB for two hours.
          qualities = sizes "1080p" 30 50 70 ++ sizes "2160p" 80 130 175;
        };
        custom_formats = formats {
          x265 = "9170d55c319f4fe40da8711ba9d8050d";
          tenBit = "a5d148168c4506b55cf53984107c396e";
          ddPlus = "185f1dd7264c4562b9022d963ac37424";
          surround51 = "77ff61788dfe1097194fd8743d7b4524";
          hdr = "493b6d1dbec3c3364c59d7607f7e3405";
          dvWithoutHdr = "923b6abef9b17f937fab56cfcf89e1f1";
          disc = "ed38b889b31be83fda192888e2286d83";
        };
      };

      sonarr.series = {
        base_url = "http://127.0.0.1:8989";
        api_key._secret = config.sops.secrets.sonarr-api-key.path;
        quality_profiles = profiles;
        custom_formats = formats {
          x265 = "c9eafd50846d299b862ca9bb6ea91950";
          tenBit = "b2550eb333d27b75833e25b8c2557b38";
          ddPlus = "63487786a8b01b7f20dd2bc90dd4a477";
          surround51 = "3fbafa924f361e66fbc6187af82dfa85";
          hdr = "505d871304820ba7106b693be6fe4a9e";
          dvWithoutHdr = "9b27ab6498ec0f31a3353992e19434ca";
          disc = "85c61753df5da1fb2aab6f2a47426b09";
        };
      };
    };
  };
}
