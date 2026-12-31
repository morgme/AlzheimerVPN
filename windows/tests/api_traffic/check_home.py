"""Exercise the actual QML reload handler with a local counting stub."""
from pathlib import Path
from tempfile import TemporaryDirectory
import subprocess
import sys

page = (Path(__file__).resolve().parents[2] / "client/ui/qml/Pages2/PageHome.qml").read_text(encoding="utf8")
handler = page[page.index("    property bool refreshing:"):page.index("    function openServerInfo()")]
for source, mock in [("ServersUiController", "servers"), ("SubscriptionUiController", "api"),
                     ("ConnectionController", "connection"), ("PageController", "page")]:
    handler = handler.replace(source, mock)
qml = """
import QtQuick
import QtTest
TestCase {
    name: "ManualRefresh"
    property int count: 0
    property var servers: ({defaultServerId:"demo",isDefaultServerFromApi:true,setProcessedServerId:function(id){}})
    property var api: ({getAccountInfo:function(){count++;return true},updateServiceFromGateway:function(){count++;return true}})
    property var connection: ({isConnectionInProgress:false,isConnected:false})
    property var dashboard: ({ru:false})
    property var page: ({showBusyIndicator:function(value){},showNotificationMessage:function(text){}})
    function updateApiProtocolState() {}
""" + handler + """
    function test_clicks() {
        compare(refreshCooldown.interval, 10000)
        for (let i=0;i<10;i++) reloadPremium(false)
        compare(count, 1)
        verify(!refreshing)
        refreshCooldown.stop()
        connection.isConnected = true
        reloadPremium(true)
        compare(count, 1)
        connection.isConnected = false
        for (let i=0;i<10;i++) reloadPremium(true)
        compare(count, 2)
        verify(!refreshing)
    }
}
"""
with TemporaryDirectory() as folder:
    (Path(folder) / "tst_home.qml").write_text(qml, encoding="utf8")
    report = Path(folder) / "report.txt"
    run = subprocess.run([sys.argv[1], "-platform", "offscreen", "-input", folder, "-o", str(report)+",txt"])
    print(report.read_text(encoding="utf8"))
    sys.exit(run.returncode)
