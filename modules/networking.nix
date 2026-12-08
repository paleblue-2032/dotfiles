{ ... }:

{
  networking.hostName = "Liberty-pad";

  networking.networkmanager.enable = true;

  # Tailscale client: join the tailnet to reach the file server.
  # No exit node, subnet router, or inbound firewall opening.
  services.tailscale = {
    enable = true;
    useRoutingFeatures = "client";

    # Gemini のカスタム MCP アプリ（Desktop Commander）向けの Funnel 公開は
    # Nix では宣言できない（services.tailscale.serve は Tailscale Services 用の
    # set-config 形式で、ノード単位の Funnel 設定とは別物）。
    # 初回だけ手動で `tailscale funnel --bg 8020` を実行する。設定は tailscaled に
    # 永続化され、再起動後も維持される。
  };
}
