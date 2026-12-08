{ inputs, pkgs, ... }:

let
  # Gemini のカスタム MCP アプリは OAuth 2.0 必須。その認証を丸ごと代行する
  # 単一 Python ファイルのプロキシ（上流リポジトリの proxy/server.py）。
  serverPy = "${inputs.gemini-desktop-commander-mcp}/proxy/server.py";

  # Funnel で配信する公開ホスト名（スキームなし）
  publicHost = "liberty-pad.taile34869.ts.net";
in

{
  # Desktop Commander を stdio から Streamable HTTP に変換するブリッジ。
  # --host 127.0.0.1 は必須（外すと認証プロキシを迂回して全インターフェースに露出する）
  systemd.user.services.desktop-commander-bridge = {
    Unit = {
      Description = "Desktop Commander MCP via supergateway (stdio -> streamable HTTP, localhost only)";
      After = [ "network.target" ];
    };

    Service = {
      Type = "simple";

      ExecStart = "${pkgs.nodejs_22}/bin/npx -y supergateway ${pkgs.lib.escapeShellArgs [
        "--stdio"
        "${pkgs.nodejs_22}/bin/npx -y @wonderwhy-er/desktop-commander"
        "--outputTransport"
        "streamableHttp"
        "--stateful"
        "--host"
        "127.0.0.1"
        "--port"
        "8010"
        "--streamableHttpPath"
        "/mcp"
      ]}";

      Restart = "on-failure";
      RestartSec = "3";
    };

    Install.WantedBy = [ "default.target" ];
  };

  systemd.user.services.mcp-auth-proxy = {
    Unit = {
      Description = "OAuth2 auth proxy in front of Desktop Commander MCP";
      After = [
        "network.target"
        "desktop-commander-bridge.service"
      ];
      Wants = [ "desktop-commander-bridge.service" ];
    };

    Service = {
      Type = "simple";
      ExecStart = "${pkgs.python3}/bin/python3 ${serverPy}";

      Environment = [
        "PYTHONUNBUFFERED=1"
        "MCP_PROXY_PORT=8020"
        "MCP_UPSTREAM_PORT=8010"
        "MCP_PROXY_CONF=%h/.config/mcp-auth-proxy"
        "MCP_PUBLIC_HOST=${publicHost}"
      ];

      Restart = "on-failure";
      RestartSec = "3";
    };

    Install.WantedBy = [ "default.target" ];
  };
}
