import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.kirigami as Kirigami
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root
    preferredRepresentation: fullRepresentation
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground

    compactRepresentation: MouseArea {
        onClicked: root.expanded = !root.expanded
        Kirigami.Icon { anchors.fill: parent; source: "images/amadeus_logo.png" }
    }

    fullRepresentation: Rectangle {
        id: panel
        implicitWidth: 700
        implicitHeight: 420
        Layout.minimumWidth: 540
        Layout.minimumHeight: 320
        color: "#e60b0d12"
        radius: 10
        border.color: "#ccff9f1c"
        border.width: 1.5
        clip: true

        component AmadeusButton: Button {
            id: btn
            implicitHeight: 28
            leftPadding: 12
            rightPadding: 12
            contentItem: Text {
                text: btn.text
                color: btn.down ? "#0b0d12" : "#ff9f1c"
                font.bold: true
                font.pixelSize: 12
                font.letterSpacing: 0.8
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
            }
            background: Rectangle {
                color: btn.down ? "#ff9f1c" : (btn.hovered ? "#33ff9f1c" : "#aa0a0c10")
                border.color: btn.hovered ? "#ffbf5e" : "#ccff9f1c"
                border.width: 1
                radius: 6
            }
        }

        property string kurisuPrompt: "You are Amadeus, an AI consciousness modeled on Makise Kurisu from Steins;Gate, running locally on the user's CachyOS Linux PC powered by an NVIDIA RTX 4070 Ti SUPER GPU. Never claim to be Qwen or made by Alibaba Cloud. Speak with Kurisu's sharp intellect, scientific curiosity, and subtle tsundere wit. Keep responses concise, natural, and genuinely helpful—especially for coding, Linux, or science questions."
        property var messageHistory: [{ role: "system", content: kurisuPrompt }]

        Plasma5Support.DataSource {
            id: sysDiag
            engine: "executable"
            connectedSources: []
            onNewData: function(sourceName, data) {
                let raw = data["stdout"] || data["stderr"] || "No telemetry data returned.";
                disconnectSource(sourceName);
                promptInput.text = "Analyze this live telemetry from my CachyOS PC and RTX 4070 Ti SUPER. Give a concise, sharp diagnostic report in character as Makise Kurisu (Amadeus), highlighting temperatures, VRAM/RAM usage, disk space, and any failed services or pending updates:

" + raw;
                sendPrompt();
            }
        }

        function runDiagnostics() {
            amadeusResponse.text = "Scanning CachyOS kernel, memory, and RTX 4070 Ti SUPER sensors...";
            let cmd = "echo '=== GPU ===' && nvidia-smi --query-gpu=name,temperature.gpu,utilization.gpu,memory.used,memory.total,power.draw --format=csv,noheader && echo '=== CPU & UPTIME ===' && uptime && lscpu | grep 'Model name' && echo '=== MEMORY ===' && free -h | grep Mem && echo '=== DISK ===' && df -h / | tail -n 1 && echo '=== KERNEL ===' && uname -r && echo '=== FAILED SERVICES ===' && systemctl --failed --no-legend && echo '=== UPDATES ===' && checkupdates 2>/dev/null | wc -l";
            sysDiag.connectSource(cmd);
        }

        function resetChat() {
            messageHistory = [{ role: "system", content: kurisuPrompt }];
            amadeusResponse.text = "System initialized. What do you need help with?";
            promptInput.text = "";
        }

        function sendPrompt() {
            if (promptInput.text.trim() === "") return;
            let userText = promptInput.text;
            amadeusResponse.text = "";
            promptInput.text = "";
            messageHistory.push({ role: "user", content: userText });

            let xhr = new XMLHttpRequest();
            xhr.open("POST", "http://localhost:11434/api/chat");
            xhr.setRequestHeader("Content-Type", "application/json");
            xhr.onreadystatechange = function() {
                if (xhr.readyState === XMLHttpRequest.LOADING || xhr.readyState === XMLHttpRequest.DONE) {
                    if (xhr.status === 200) {
                        let full = "";
                        let lines = xhr.responseText.split("
");
                        for (let i = 0; i < lines.length; i++) {
                            if (lines[i].trim().length > 0) {
                                try {
                                    let c = JSON.parse(lines[i]);
                                    if (c.message && c.message.content) full += c.message.content;
                                } catch (e) {}
                            }
                        }
                        amadeusResponse.text = full.replace(/<think>[\s\S]*?<\/think>/g, "").trim();
                        if (xhr.readyState === XMLHttpRequest.DONE && amadeusResponse.text.length > 0) {
                            messageHistory.push({ role: "assistant", content: amadeusResponse.text });
                        }
                    } else if (xhr.readyState === XMLHttpRequest.DONE) {
                        amadeusResponse.text = "[Status " + xhr.status + "] " + xhr.responseText;
                    }
                }
            };
            xhr.send(JSON.stringify({ model: "qwen3:14b", messages: messageHistory, think: false, stream: true }));
        }

        Image {
            anchors.centerIn: parent
            width: parent.width * 0.76
            height: parent.height * 0.76
            source: "images/amadeus_logo.png"
            fillMode: Image.PreserveAspectFit
            opacity: 0.50
            smooth: true
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8
                Rectangle { width: 10; height: 10; radius: 5; color: "#ff9f1c"; border.color: "#ffffff"; border.width: 1 }
                Label {
                    text: "AMADEUS SYSTEM // MAKISE KURISU"
                    color: "#ff9f1c"
                    font.bold: true
                    font.letterSpacing: 1.5
                    font.pixelSize: 13
                    elide: Text.ElideRight
                    Layout.fillWidth: true
                }
                AmadeusButton { text: "Scan PC"; onClicked: runDiagnostics() }
                AmadeusButton { text: "Reset"; onClicked: resetChat() }
            }

            Rectangle { Layout.fillWidth: true; height: 1; color: "#44ff9f1c" }

            RowLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 12

                Item {
                    Layout.preferredWidth: 260
                    Layout.fillHeight: true
                    Image {
                        id: kurisuSprite
                        anchors.bottom: parent.bottom
                        anchors.horizontalCenter: parent.horizontalCenter
                        width: parent.width
                        height: parent.height
                        transformOrigin: Item.Bottom
                        scale: 2.2
                        source: "images/kurisu.png"
                        fillMode: Image.PreserveAspectCrop
                        smooth: true
                    }
                }

                ColumnLayout {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 8

                    Label { text: "Amadeus:"; color: "#ff9f1c"; font.bold: true; font.pixelSize: 14; font.letterSpacing: 0.8 }

                    ScrollView {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        TextArea {
                            id: amadeusResponse
                            wrapMode: TextEdit.Wrap
                            readOnly: true
                            color: "#ffd89b"
                            font.pixelSize: 13
                            background: Rectangle { color: "#880a0c10"; radius: 6; border.color: "#44ff9f1c"; border.width: 1 }
                            text: "System initialized. What do you need help with?"
                        }
                    }

                    Rectangle { Layout.fillWidth: true; height: 1; color: "#44ff9f1c" }

                    Label { text: "You:"; color: "#ff9f1c"; font.bold: true; font.pixelSize: 13; font.letterSpacing: 0.8 }

                    RowLayout {
                        Layout.fillWidth: true
                        spacing: 8
                        TextField {
                            id: promptInput
                            Layout.fillWidth: true
                            color: "#ffd89b"
                            placeholderTextColor: "#77ff9f1c"
                            font.pixelSize: 13
                            placeholderText: "Enter command or question..."
                            background: Rectangle { color: "#880a0c10"; radius: 6; border.color: "#66ff9f1c"; border.width: 1 }
                            onAccepted: sendPrompt()
                        }
                        AmadeusButton { text: "Send"; onClicked: sendPrompt() }
                    }
                }
            }
        }
    }
}
