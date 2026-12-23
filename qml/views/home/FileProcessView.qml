import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Dialogs
import QtQuick.Effects
import QtQuick.Layouts
import "../../theme"
import "../../components"
import QuantEnc.Models 1.0

Item {
    id: processRoot
    signal backRequested()

    Shortcut {
        sequences: [StandardKey.Open]
        enabled: processRoot.visible && !decryptPopup.opened && !passwordGenPopup.opened && !processRoot.isBusy
        onActivated: addMoreFilesPicker.open()
    }
    Shortcut {
        sequence: "Esc"
        enabled: processRoot.visible && !decryptPopup.opened && !passwordGenPopup.opened && !processRoot.isBusy
        onActivated: processRoot.backRequested()
    }
    Shortcut {
        sequences: ["Ctrl+Return", "Ctrl+Enter"]
        enabled: processRoot.visible && !decryptPopup.opened && !passwordGenPopup.opened && processRoot.canStartEncryption
        onActivated: processRoot.triggerEncryption()
    }

    // --- Encryption Configuration State ---
    property bool batchTarMode: false            // false = One by One (.age), true = Single .tar.age
    property string archiveNameInput: ""
    property string encryptMethod: "passphrase"  // "passphrase" (PQ Storage) | "key" (Multi-Recipient PQ)
    property var selectedStoredPubKeys: []       // list of selected saved PQ public keys
    property string encryptPassphrase: ""
    property string encryptPassphraseConfirm: ""

    // --- Password Generator Modal State (28-Char ~174-bit PQ | 10-Word ~129-bit PQ) ---
    property string generatedPassphrase: ""
    property bool genWordMode: false   // false = 28 random chars (default), true = 10 EFF words
    property bool genCopied: false

    function regeneratePassphrase() {
        generatedPassphrase = FileListModel.generatePassphrase(genWordMode)
        genCopied = false
    }

    function openPasswordGenModal() {
        genWordMode = false
        regeneratePassphrase()
        passwordGenPopup.open()
    }

    function copyGeneratedPassphrase() {
        if (!generatedPassphrase) return
        FileListModel.copyToClipboard(generatedPassphrase)
        genCopied = true
    }

    function applyGeneratedPassphrase() {
        if (!genCopied || !generatedPassphrase) return
        encryptPassphrase = generatedPassphrase
        encryptPassphraseConfirm = generatedPassphrase
        passwordGenPopup.close()
    }

    function toggleStoredRecipient(pubKey) {
        var list = selectedStoredPubKeys.slice()
        var idx = list.indexOf(pubKey)
        if (idx >= 0) list.splice(idx, 1)
        else list.push(pubKey)
        selectedStoredPubKeys = list
    }

    // --- One-by-One Decryption Modal State ---
    property string decryptTargetPath: ""
    property string decryptTargetName: ""
    property string decryptTargetCategory: ""    // "encrypted_password" | "encrypted_key"
    property string decryptPassphraseInput: ""
    property string decryptKeyMode: "all_stored" // "all_stored" | "url"
    property string decryptCustomKeyPath: ""

    // --- Row Error Hover-Grace Card State ---
    property string hoveredErrorName: ""
    property string hoveredErrorText: ""
    property bool isErrorIconHovered: false
    property bool isErrorCardHovered: false
    readonly property bool showRowErrorCard: hoveredErrorText !== ""
                                             && (isErrorIconHovered || isErrorCardHovered || errorHideTimer.running)

    Timer {
        id: errorHideTimer
        interval: 150
        repeat: false
        onTriggered: {
            if (!processRoot.isErrorIconHovered && !processRoot.isErrorCardHovered) {
                processRoot.hoveredErrorName = ""
                processRoot.hoveredErrorText = ""
            }
        }
    }

    readonly property bool isBusy: FileListModel.isInspecting || FileListModel.isProcessing
    readonly property bool passphraseMismatch: encryptMethod === "passphrase"
                                               && encryptPassphraseConfirm.length > 0
                                               && encryptPassphrase !== encryptPassphraseConfirm

    function resetState() {
        batchTarMode = false
        archiveNameInput = ""
        encryptMethod = "passphrase"
        selectedStoredPubKeys = []
        encryptPassphrase = ""
        encryptPassphraseConfirm = ""
        generatedPassphrase = ""
        genCopied = false
        if (passwordGenPopup.opened) {
            passwordGenPopup.close()
        }
        errorHideTimer.stop()
        isErrorIconHovered = false
        isErrorCardHovered = false
        hoveredErrorName = ""
        hoveredErrorText = ""
        closeDecryptModal()
    }

    function openDecryptModal(filePath, fileName, category) {
        decryptTargetPath = filePath
        decryptTargetName = fileName
        decryptTargetCategory = category
        decryptPassphraseInput = ""
        decryptKeyMode = "all_stored"
        decryptCustomKeyPath = ""
        decryptPopup.open()
    }

    function closeDecryptModal() {
        decryptTargetPath = ""
        decryptTargetName = ""
        decryptTargetCategory = ""
        decryptPassphraseInput = ""
        decryptCustomKeyPath = ""
        if (decryptPopup.opened) {
            decryptPopup.close()
        }
    }

    function openContainingFolder(filePath) {
        if (!filePath || filePath === "") return
        var normalized = filePath.replace(/\\/g, "/")
        var lastSlash = normalized.lastIndexOf("/")
        var folderPath = lastSlash > 0 ? normalized.substring(0, lastSlash) : normalized
        var url = folderPath.startsWith("/") ? ("file://" + folderPath) : ("file:///" + folderPath)
        Qt.openUrlExternally(url)
    }

    function triggerEncryption() {
        if (!canStartEncryption) return
        FileListModel.encryptUnencrypted(
            processRoot.batchTarMode,
            processRoot.encryptMethod,
            processRoot.selectedStoredPubKeys,
            processRoot.encryptPassphrase,
            processRoot.archiveNameInput
        )
        processRoot.encryptPassphrase = ""
        processRoot.encryptPassphraseConfirm = ""
    }

    function triggerDecryption() {
        if (!canStartDecryption) return
        var targetPath = processRoot.decryptTargetPath
        if (processRoot.decryptTargetCategory === "encrypted_password") {
            var pw = processRoot.decryptPassphraseInput
            processRoot.closeDecryptModal()
            FileListModel.decryptWithPassword(targetPath, pw)
        } else {
            var mode = processRoot.decryptKeyMode
            var kPath = processRoot.decryptCustomKeyPath
            processRoot.closeDecryptModal()
            FileListModel.decryptWithKey(targetPath, mode, kPath)
        }
    }

    readonly property bool canStartEncryption: {
        if (FileListModel.unencryptedCount === 0 || processRoot.isBusy) return false
        if (encryptMethod === "key") {
            return selectedStoredPubKeys.length > 0
        } else {
            return encryptPassphrase.length > 0 && encryptPassphrase === encryptPassphraseConfirm
        }
    }

    readonly property bool canStartDecryption: {
        if (decryptTargetPath === "" || processRoot.isBusy) return false
        if (decryptTargetCategory === "encrypted_password") {
            return decryptPassphraseInput.length > 0
        }
        if (decryptKeyMode === "all_stored") return true
        return decryptCustomKeyPath.trim() !== ""
    }

    FileDialog {
        id: addMoreFilesPicker
        title: "Add more files"
        fileMode: FileDialog.OpenFiles
        onAccepted: {
            if (selectedFiles.length > 0) {
                FileListModel.addUrls(selectedFiles)
                FileListModel.inspectAll()
            }
        }
    }

    FileDialog {
        id: decryptIdentityPicker
        title: "Select Private Key / Identity File"
        fileMode: FileDialog.OpenFile
        onAccepted: {
            processRoot.decryptCustomKeyPath = FileListModel.urlToLocalPath(selectedFile.toString())
        }
    }

    // Subtle spatial watermark
    MatIcon {
        anchors.centerIn: parent
        text: "verified_user"
        font.pixelSize: 400
        color: Theme.specularTopLeft
        opacity: 0.25
    }

    // Drop additional files directly onto workspace
    DropArea {
        id: workspaceDropArea
        anchors.fill: parent
        enabled: processRoot.enabled && !processRoot.isBusy
        onDropped: (drop) => {
            if (drop.hasUrls) {
                FileListModel.addUrls(drop.urls)
                FileListModel.inspectAll()
            }
        }
    }

    Column {
        anchors.centerIn: parent
        width: Math.min(parent.width - 28, 760)
        spacing: 12

        // 1. Glass Header Bar with Back Navigation, Progress Indicator & + Add Files
        Item {
            width: parent.width
            height: 40

            GlassButton {
                id: backToSelectBtn
                width: 38
                height: 38
                btnRadius: Theme.radiusInput
                anchors.left: parent.left
                anchors.verticalCenter: parent.verticalCenter
                leveled: backSelectMouse.pressed
                hovered: backSelectMouse.containsMouse
                enabled: !processRoot.isBusy
                opacity: enabled ? 1.0 : 0.5
                onClicked: processRoot.backRequested()

                MatIcon {
                    anchors.centerIn: parent
                    text: "arrow_back"
                    font.pixelSize: 20
                    color: Theme.textSecondary
                }

                MouseArea {
                    id: backSelectMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: parent.clicked()
                }
            }

            Column {
                anchors.left: backToSelectBtn.right
                anchors.leftMargin: 12
                anchors.verticalCenter: parent.verticalCenter
                spacing: 1

                Text {
                    text: FileListModel.isInspecting
                          ? "Analyzing Files..."
                          : "Workspace (" + FileListModel.count + ")"
                    font.pixelSize: 16
                    font.bold: true
                    color: Theme.textPrimary
                }

                Text {
                    text: FileListModel.unencryptedCount + " plain  •  " + FileListModel.encryptedCount + " encrypted"
                    font.pixelSize: 11
                    color: Theme.textMuted
                }
            }

            Row {
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                spacing: 8

                // Global Indeterminate / Active Progress Pill
                Rectangle {
                    id: globalProgressPill
                    visible: processRoot.isBusy
                    height: 32
                    width: busyRow.implicitWidth + 24
                    radius: Theme.radiusInput
                    color: Theme.x25519BadgeBg
                    border.color: Theme.x25519PillBorder
                    border.width: 1
                    clip: true

                    Rectangle {
                        id: progressSweep
                        height: 2.5
                        width: parent.width * 0.42
                        anchors.bottom: parent.bottom
                        radius: 1.25
                        color: Theme.x25519Accent

                        SequentialAnimation on x {
                            running: globalProgressPill.visible
                            loops: Animation.Infinite
                            NumberAnimation {
                                from: -progressSweep.width
                                to: globalProgressPill.width
                                duration: 1100
                                easing.type: Easing.InOutQuad
                            }
                        }
                    }

                    Row {
                        id: busyRow
                        anchors.centerIn: parent
                        spacing: 6

                        MatIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "sync"
                            font.pixelSize: 15
                            color: Theme.x25519Accent

                            RotationAnimation on rotation {
                                running: globalProgressPill.visible
                                loops: Animation.Infinite
                                from: 0
                                to: 360
                                duration: 1200
                            }
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: FileListModel.isInspecting ? "Inspecting..." : "Encrypting / Decrypting..."
                            font.pixelSize: 11
                            font.bold: true
                            color: Theme.x25519Accent
                        }
                    }
                }

                // Inline + Add Files Button
                GlassButton {
                    visible: !processRoot.isBusy
                    height: 34
                    width: addMoreRow.implicitWidth + 20
                    btnRadius: Theme.radiusInput
                    leveled: addMoreMouse.pressed
                    hovered: addMoreMouse.containsMouse

                    Row {
                        id: addMoreRow
                        anchors.centerIn: parent
                        spacing: 5

                        MatIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "add"
                            font.pixelSize: 16
                            color: Theme.x25519Accent
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Add Files"
                            font.pixelSize: 11
                            font.bold: true
                            color: Theme.textPrimary
                        }
                    }

                    MouseArea {
                        id: addMoreMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: addMoreFilesPicker.open()
                    }
                }
            }
        }

        // 2. Frosted Glass File List with Circular Icon Progress Rings & Actions
        // Shared File Row Delegate Component (used by Top Encrypted & Bottom Plain lists)
        Component {
            id: workspaceFileRowComponent

            Rectangle {
                id: fileRowCard
                readonly property var itemModel: parent ? parent : ({})
                readonly property bool isEncryptedSection: (itemModel.section || "") === "encrypted"
                readonly property bool isDone: (itemModel.status || "") === "done"

                width: parent ? parent.width : 0
                height: 48
                radius: Theme.radiusInput
                color: Theme.glassSurfaceElevated
                border.color: itemModel.status === "error"
                              ? Theme.dangerBorder
                              : (isDone ? Theme.successBorder : Theme.specularTopLeft)
                border.width: 1
                clip: true

                RowLayout {
                    anchors.fill: parent
                    anchors.leftMargin: 12
                    anchors.rightMargin: 10
                    spacing: 10

                    // Status Icon + Circular Progress Ring + Hover-Grace Error Trigger
                    Item {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        Layout.alignment: Qt.AlignVCenter

                        Rectangle {
                            anchors.fill: parent
                            radius: 9
                            color: {
                                if (isDone) return Theme.successBg
                                if (itemModel.status === "error") return Theme.dangerBg
                                if (!isEncryptedSection) return Theme.warningBg
                                if (itemModel.encryptionKind === "legacy") return Theme.warningBg
                                return Theme.pqBadgeBg
                            }
                            border.color: {
                                if (isDone) return Theme.successBorder
                                if (itemModel.status === "error") return Theme.dangerBorder
                                return "transparent"
                            }
                            border.width: 1
                        }

                        Canvas {
                            id: progressRing
                            anchors.fill: parent
                            visible: itemModel.status === "inspecting" || itemModel.status === "processing"
                            rotation: itemModel.status === "inspecting" ? spinnerRotation : 0

                            property real spinnerRotation: 0
                            readonly property real progressValue: itemModel.progress !== undefined ? itemModel.progress : 0.0
                            readonly property string ringColor: Theme.pqAccent

                            onProgressValueChanged: requestPaint()
                            onVisibleChanged: if (visible) requestPaint()

                            NumberAnimation on spinnerRotation {
                                running: itemModel.status === "inspecting"
                                loops: Animation.Infinite
                                from: 0
                                to: 360
                                duration: 900
                            }

                            onPaint: {
                                var ctx = getContext("2d")
                                ctx.reset()
                                var cx = width / 2
                                var cy = height / 2
                                var r = Math.min(cx, cy) - 2.5

                                ctx.lineWidth = 2.4
                                ctx.lineCap = "round"

                                if (itemModel.status === "inspecting") {
                                    ctx.strokeStyle = ringColor
                                    ctx.beginPath()
                                    ctx.arc(cx, cy, r, 0, Math.PI * 1.35)
                                    ctx.stroke()
                                } else if (itemModel.status === "processing") {
                                    ctx.globalAlpha = 0.2
                                    ctx.strokeStyle = ringColor
                                    ctx.beginPath()
                                    ctx.arc(cx, cy, r, 0, Math.PI * 2)
                                    ctx.stroke()

                                    ctx.globalAlpha = 1.0
                                    var clamped = Math.max(0.02, Math.min(1.0, progressValue))
                                    var startAngle = -Math.PI / 2
                                    var endAngle = startAngle + (Math.PI * 2 * clamped)
                                    ctx.beginPath()
                                    ctx.arc(cx, cy, r, startAngle, endAngle)
                                    ctx.stroke()
                                }
                            }
                        }

                        MatIcon {
                            anchors.centerIn: parent
                            visible: itemModel.status !== "processing"
                            font.pixelSize: 17
                            text: {
                                if (isDone) return "check_circle"
                                if (itemModel.status === "error") return "error"
                                if (!isEncryptedSection) return "lock_open"
                                if (itemModel.category === "encrypted_password") return "password"
                                return "vpn_key"
                            }
                            color: {
                                if (isDone) return Theme.successText
                                if (itemModel.status === "error") return Theme.dangerHover
                                if (!isEncryptedSection) return Theme.warningText
                                if (itemModel.encryptionKind === "legacy") return Theme.warningText
                                return Theme.pqAccent
                            }
                        }

                        Text {
                            anchors.centerIn: parent
                            visible: itemModel.status === "processing"
                            text: Math.round(progressRing.progressValue * 100) + "%"
                            font.pixelSize: 8
                            font.bold: true
                            color: progressRing.ringColor
                        }

                        HoverHandler {
                            enabled: itemModel.status === "error"
                            onHoveredChanged: {
                                if (hovered) {
                                    errorHideTimer.stop()
                                    processRoot.isErrorIconHovered = true
                                    processRoot.hoveredErrorName = itemModel.name
                                    processRoot.hoveredErrorText = itemModel.statusMessage !== ""
                                                                   ? itemModel.statusMessage
                                                                   : "An unknown error occurred while processing this file."
                                } else {
                                    processRoot.isErrorIconHovered = false
                                    errorHideTimer.restart()
                                }
                            }
                        }
                    }

                    // Decrypt Button (Left side of file, Encrypted items before completion)
                    GlassButton {
                        visible: isEncryptedSection && !isDone
                        Layout.preferredWidth: 84
                        Layout.preferredHeight: 30
                        Layout.alignment: Qt.AlignVCenter
                        btnRadius: 9
                        enabled: !processRoot.isBusy
                        opacity: enabled ? 1.0 : 0.5
                        leveled: decryptBtnMouse.pressed
                        hovered: decryptBtnMouse.containsMouse
                        tintColor: Theme.pqBadgeBg

                        Row {
                            anchors.centerIn: parent
                            spacing: 4

                            MatIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "lock_open"
                                font.pixelSize: 14
                                color: Theme.pqAccent
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Decrypt"
                                font.pixelSize: 11
                                font.bold: true
                                color: Theme.pqAccent
                            }
                        }

                        MouseArea {
                            id: decryptBtnMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: processRoot.openDecryptModal(itemModel.fullPath, itemModel.name, itemModel.category)
                        }
                    }

                    // Name & Clean File Path Subtext
                    Column {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 1

                        Text {
                            width: parent.width
                            text: itemModel.name
                            font.pixelSize: 12
                            font.bold: true
                            color: Theme.textPrimary
                            elide: Text.ElideMiddle
                        }

                        Text {
                            width: parent.width
                            text: itemModel.fullPath
                            font.pixelSize: 10
                            elide: Text.ElideMiddle
                            color: isDone ? Theme.successText : Theme.textSubtle
                        }
                    }

                    // Classification / Result StatusPill Badge
                    StatusPill {
                        Layout.alignment: Qt.AlignVCenter
                        text: {
                            if (itemModel.status === "inspecting") return "Scanning"
                            if (isDone) return isEncryptedSection ? "Decrypted" : "PQ Encrypted"
                            if (!isEncryptedSection) return "Plain"
                            if (itemModel.encryptionKind === "passphrase") return "PQ Pass"
                            if (itemModel.encryptionKind === "pq") return "PQ Key"
                            if (itemModel.encryptionKind === "legacy") return "Legacy Key"
                            return "Encrypted"
                        }
                        variant: {
                            if (itemModel.status === "inspecting") return "neutral"
                            if (isDone) return "pq"
                            if (!isEncryptedSection) return "warning"
                            if (itemModel.encryptionKind === "legacy") return "warning"
                            return "pq"
                        }
                    }

                    // Redesigned "Open Folder" Pill Action (Shown when Done)
                    Rectangle {
                        visible: isDone
                        Layout.preferredHeight: 28
                        Layout.preferredWidth: openFolderRow.implicitWidth + 18
                        Layout.alignment: Qt.AlignVCenter
                        radius: 14
                        color: openFolderMouse.containsMouse ? Qt.rgba(0.13, 0.77, 0.37, 0.24) : Theme.successBg
                        border.color: Theme.successBorder
                        border.width: 1

                        Row {
                            id: openFolderRow
                            anchors.centerIn: parent
                            spacing: 5

                            MatIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "folder_open"
                                font.pixelSize: 14
                                color: Theme.successText
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "Open Folder"
                                font.pixelSize: 11
                                font.bold: true
                                color: Theme.successText
                            }
                        }

                        MouseArea {
                            id: openFolderMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: processRoot.openContainingFolder(itemModel.fullPath)
                        }
                    }

                    // Remove Row Button
                    GlassButton {
                        Layout.preferredWidth: 28
                        Layout.preferredHeight: 28
                        Layout.alignment: Qt.AlignVCenter
                        btnRadius: 8
                        enabled: !processRoot.isBusy
                        opacity: enabled ? 0.9 : 0.4
                        leveled: removeRowMouse.pressed
                        hovered: removeRowMouse.containsMouse
                        tintColor: removeRowMouse.containsMouse ? Theme.dangerBg : "transparent"

                        MatIcon {
                            anchors.centerIn: parent
                            text: "close"
                            font.pixelSize: 15
                            color: removeRowMouse.containsMouse ? Theme.dangerHover : Theme.textSubtle
                        }

                        MouseArea {
                            id: removeRowMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: FileListModel.removeByPath(itemModel.fullPath)
                        }
                    }
                }
            }
        }

        // 2A. TOP SECTION: Encrypted Files (Decrypt)
        Rectangle {
            width: parent.width
            height: encSectionCol.implicitHeight + 16
            radius: Theme.radiusCard
            color: workspaceDropArea.containsDrag ? Theme.glassSurfaceElevated : Theme.glassSurfaceSubtle
            border.color: Theme.pqPillBorder
            border.width: 1.25
            visible: FileListModel.encryptedSectionCount > 0

            Behavior on color { ColorAnimation { duration: 140 } }

            Column {
                id: encSectionCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 8
                spacing: 6

                Text {
                    leftPadding: 4
                    text: "ENCRYPTED FILES (" + FileListModel.encryptedSectionCount + ")"
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.pqAccent
                }

                Flickable {
                    width: parent.width
                    height: Math.min(encRepeaterCol.implicitHeight, 130)
                    contentHeight: encRepeaterCol.implicitHeight
                    clip: true

                    Column {
                        id: encRepeaterCol
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: FileListModel

                            delegate: Loader {
                                readonly property string name: model.name || ""
                                readonly property string fullPath: model.fullPath || ""
                                readonly property string category: model.category || ""
                                readonly property string section: model.section || ""
                                readonly property string encryptionKind: model.encryptionKind || ""
                                readonly property string status: model.status || ""
                                readonly property string statusMessage: model.statusMessage || ""
                                readonly property real progress: model.progress !== undefined ? model.progress : 0.0

                                visible: section === "encrypted"
                                width: encRepeaterCol.width
                                height: visible ? 48 : 0
                                sourceComponent: visible ? workspaceFileRowComponent : null
                            }
                        }
                    }
                }
            }
        }

        // 2B. BOTTOM SECTION: Plain Files + Attached Encryption Control Deck
        Rectangle {
            width: parent.width
            height: plainSectionCol.implicitHeight + 18
            radius: Theme.radiusCard
            color: workspaceDropArea.containsDrag ? Theme.glassSurfaceElevated : Theme.glassSurface
            border.color: workspaceDropArea.containsDrag ? Theme.borderFocus : Theme.specularTopLeft
            border.width: 1.25
            visible: FileListModel.unencryptedSectionCount > 0

            Behavior on color { ColorAnimation { duration: 140 } }

            Rectangle {
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 1
                height: 36
                radius: parent.radius - 1
                gradient: Gradient {
                    GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.35) }
                    GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                }
            }

            Column {
                id: plainSectionCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 9
                spacing: 8

                Text {
                    leftPadding: 4
                    text: "PLAIN FILES (" + FileListModel.unencryptedSectionCount + ")"
                    font.pixelSize: 10
                    font.bold: true
                    color: Theme.textSubtle
                }

                Flickable {
                    width: parent.width
                    height: Math.min(plainRepeaterCol.implicitHeight, 130)
                    contentHeight: plainRepeaterCol.implicitHeight
                    clip: true

                    Column {
                        id: plainRepeaterCol
                        width: parent.width
                        spacing: 6

                        Repeater {
                            model: FileListModel

                            delegate: Loader {
                                readonly property string name: model.name || ""
                                readonly property string fullPath: model.fullPath || ""
                                readonly property string category: model.category || ""
                                readonly property string section: model.section || ""
                                readonly property string encryptionKind: model.encryptionKind || ""
                                readonly property string status: model.status || ""
                                readonly property string statusMessage: model.statusMessage || ""
                                readonly property real progress: model.progress !== undefined ? model.progress : 0.0

                                visible: section === "unencrypted"
                                width: plainRepeaterCol.width
                                height: visible ? 48 : 0
                                sourceComponent: visible ? workspaceFileRowComponent : null
                            }
                        }
                    }
                }

                // 3. Attached Encryption Control Deck (PQ Storage vs Multi-Recipient PQ Keys)
                Column {
                    id: encryptPanelCol
                    width: parent.width
                    spacing: 9
                    visible: FileListModel.unencryptedCount > 0 && !FileListModel.isInspecting

                    Rectangle {
                        width: parent.width
                        height: 1
                        color: Theme.borderDefault
                    }

                    // Row A: Passphrase vs Post-Quantum Keys Switch
                    Row {
                        width: parent.width
                        spacing: 8

                        Rectangle {
                            id: passphraseMethodCard
                            readonly property bool selected: processRoot.encryptMethod === "passphrase"
                            width: (parent.width - 8) / 2
                            height: 48
                            radius: Theme.radiusInput
                            activeFocusOnTab: true
                            color: selected ? Theme.pqBadgeBg : Theme.glassSurfaceSubtle
                            border.color: activeFocus ? Theme.borderFocus : (selected ? Theme.pqPillBorder : Theme.specularTopLeft)
                            border.width: (activeFocus || selected) ? 1.5 : 1

                            Keys.onSpacePressed: processRoot.encryptMethod = "passphrase"
                            Keys.onReturnPressed: processRoot.encryptMethod = "passphrase"

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 9

                                MatIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "enhanced_encryption"
                                    font.pixelSize: 20
                                    color: passphraseMethodCard.selected ? Theme.pqAccent : Theme.textSubtle
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 34
                                    spacing: 1

                                    Row {
                                        spacing: 6
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "Passphrase"
                                            font.pixelSize: 12
                                            font.bold: true
                                            color: passphraseMethodCard.selected ? Theme.pqAccent : Theme.textPrimary
                                        }
                                        StatusPill {
                                            anchors.verticalCenter: parent.verticalCenter
                                            height: 15
                                            text: "PQ-Safe"
                                            variant: "pq"
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        text: "Optimal for personal storage"
                                        font.pixelSize: 10
                                        color: Theme.textMuted
                                        elide: Text.ElideRight
                                    }
                                }
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    passphraseMethodCard.forceActiveFocus()
                                    processRoot.encryptMethod = "passphrase"
                                }
                            }
                        }

                        Rectangle {
                            id: keyMethodCard
                            readonly property bool selected: processRoot.encryptMethod === "key"
                            width: (parent.width - 8) / 2
                            height: 48
                            radius: Theme.radiusInput
                            activeFocusOnTab: true
                            color: selected ? Theme.pqBadgeBg : Theme.glassSurfaceSubtle
                            border.color: activeFocus ? Theme.borderFocus : (selected ? Theme.pqPillBorder : Theme.specularTopLeft)
                            border.width: (activeFocus || selected) ? 1.5 : 1

                            Keys.onSpacePressed: processRoot.encryptMethod = "key"
                            Keys.onReturnPressed: processRoot.encryptMethod = "key"

                            Row {
                                anchors.fill: parent
                                anchors.leftMargin: 12
                                anchors.rightMargin: 10
                                spacing: 9

                                MatIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "group_add"
                                    font.pixelSize: 20
                                    color: keyMethodCard.selected ? Theme.pqAccent : Theme.textSubtle
                                }

                                Column {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width - 34
                                    spacing: 1

                                    Row {
                                        spacing: 6
                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: "Post-Quantum Keys"
                                            font.pixelSize: 12
                                            font.bold: true
                                            color: keyMethodCard.selected ? Theme.pqAccent : Theme.textPrimary
                                        }
                                        StatusPill {
                                            anchors.verticalCenter: parent.verticalCenter
                                            height: 15
                                            text: "Multi-Recipient"
                                            variant: "pq"
                                        }
                                    }

                                    Text {
                                        width: parent.width
                                        text: "Select one or more PQ recipients"
                                        font.pixelSize: 10
                                        color: Theme.textMuted
                                        elide: Text.ElideRight
                                    }
                                }
                            }
                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    keyMethodCard.forceActiveFocus()
                                    processRoot.encryptMethod = "key"
                                }
                            }
                        }
                    }

                    // Row B: Packaging Slider (One by One .age vs Bundle .tar.age)
                    Rectangle {
                        id: packagingSlider
                        readonly property bool canArchive: FileListModel.unencryptedCount > 1
                        width: parent.width
                        height: 32
                        radius: 10
                        color: Theme.glassSurfaceSubtle
                        border.color: Theme.specularTopLeft
                        border.width: 1

                        onCanArchiveChanged: {
                            if (!canArchive && processRoot.batchTarMode) {
                                processRoot.batchTarMode = false
                            }
                        }

                        Rectangle {
                            width: (parent.width - 6) / 2
                            height: parent.height - 6
                            radius: 8
                            y: 3
                            x: !processRoot.batchTarMode ? 3 : (parent.width / 2)
                            color: Theme.glassSurfaceElevated
                            border.color: Theme.specularTopLeft
                            border.width: 1

                            Behavior on x {
                                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                            }
                        }

                        Row {
                            anchors.fill: parent

                            Item {
                                width: parent.width / 2
                                height: parent.height

                                Text {
                                    anchors.centerIn: parent
                                    text: "One by One (.age)"
                                    font.pixelSize: 11
                                    font.bold: !processRoot.batchTarMode
                                    color: !processRoot.batchTarMode ? Theme.textPrimary : Theme.textSubtle
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: processRoot.batchTarMode = false
                                }
                            }

                            Item {
                                width: parent.width / 2
                                height: parent.height
                                opacity: packagingSlider.canArchive ? 1.0 : 0.45

                                Text {
                                    anchors.centerIn: parent
                                    text: "All at Once (.tar.age)"
                                    font.pixelSize: 11
                                    font.bold: processRoot.batchTarMode
                                    color: processRoot.batchTarMode ? Theme.pqAccent : Theme.textSubtle
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    enabled: packagingSlider.canArchive
                                    cursorShape: enabled ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                                    onClicked: processRoot.batchTarMode = true
                                }
                            }
                        }
                    }

                    GlassInput {
                        width: parent.width
                        height: 36
                        visible: processRoot.batchTarMode
                        placeholderText: "Archive name (optional, defaults to first file name .tar.age)"
                        text: processRoot.archiveNameInput
                        onTextChanged: processRoot.archiveNameInput = text
                    }

                    // Row C1: Passphrase Input + Confirm + Generate Button
                    Row {
                        width: parent.width
                        spacing: 8
                        visible: processRoot.encryptMethod === "passphrase"

                        GlassInput {
                            width: (parent.width - 114) / 2
                            height: 38
                            showPasswordToggle: true
                            placeholderText: "Enter storage passphrase..."
                            text: processRoot.encryptPassphrase
                            onTextChanged: processRoot.encryptPassphrase = text
                            Keys.onReturnPressed: processRoot.triggerEncryption()
                            Keys.onEnterPressed: processRoot.triggerEncryption()
                        }

                        GlassInput {
                            width: (parent.width - 114) / 2
                            height: 38
                            showPasswordToggle: true
                            placeholderText: "Confirm passphrase..."
                            text: processRoot.encryptPassphraseConfirm
                            onTextChanged: processRoot.encryptPassphraseConfirm = text
                            Keys.onReturnPressed: processRoot.triggerEncryption()
                            Keys.onEnterPressed: processRoot.triggerEncryption()
                        }

                        GlassButton {
                            width: 98
                            height: 38
                            btnRadius: 10
                            leveled: genPassMouse.pressed
                            hovered: genPassMouse.containsMouse
                            tintColor: Theme.pqBadgeBg
                            onClicked: processRoot.openPasswordGenModal()

                            Row {
                                anchors.centerIn: parent
                                spacing: 5

                                MatIcon {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "casino"
                                    font.pixelSize: 16
                                    color: Theme.pqAccent
                                }

                                Text {
                                    anchors.verticalCenter: parent.verticalCenter
                                    text: "Generate"
                                    font.pixelSize: 11
                                    font.bold: true
                                    color: Theme.pqAccent
                                }
                            }

                            MouseArea {
                                id: genPassMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: parent.clicked()
                            }
                        }
                    }
                    // Row C2: Multi-Recipient Saved PQ Key Selector
                    Column {
                        width: parent.width
                        spacing: 8
                        visible: processRoot.encryptMethod === "key"

                        Text {
                            width: parent.width
                            text: KeyListModel.count === 0
                                  ? "No keys saved yet — add or import a Post-Quantum key in the Keys tab."
                                  : "Recipients selected: " + processRoot.selectedStoredPubKeys.length
                            font.pixelSize: 11
                            font.bold: KeyListModel.count > 0
                            color: KeyListModel.count === 0 ? Theme.textMuted : Theme.textSecondary
                        }

                        Flow {
                            width: parent.width
                            spacing: 6
                            visible: KeyListModel.count > 0

                            Repeater {
                                model: KeyListModel

                                delegate: Rectangle {
                                    readonly property bool isPQKey: Boolean(model.isPQ) || (model.keyType || "").toUpperCase() === "PQ"
                                    readonly property bool isSelected: processRoot.selectedStoredPubKeys.indexOf(model.publicKey) !== -1
                                    visible: isPQKey
                                    height: 30
                                    width: visible ? (chipRow.implicitWidth + 18) : 0
                                    radius: 9
                                    color: isSelected ? Theme.pqBadgeBg : Theme.glassSurfaceElevated
                                    border.color: isSelected ? Theme.pqAccent : Theme.specularTopLeft
                                    border.width: isSelected ? 1.5 : 1

                                    Row {
                                        id: chipRow
                                        anchors.centerIn: parent
                                        spacing: 5

                                        MatIcon {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: isSelected ? "check_circle" : "enhanced_encryption"
                                            font.pixelSize: 14
                                            color: Theme.pqAccent
                                        }

                                        Text {
                                            anchors.verticalCenter: parent.verticalCenter
                                            text: model.name
                                            font.pixelSize: 11
                                            font.bold: isSelected
                                            color: Theme.textPrimary
                                        }
                                    }

                                    MouseArea {
                                        anchors.fill: parent
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: processRoot.toggleStoredRecipient(model.publicKey)
                                    }
                                }
                            }
                        }
                    }

                    // Row D: Execute Encryption Button
                    GlassButton {
                        width: parent.width
                        height: 40
                        btnRadius: 11
                        leveled: runEncryptMouse.pressed
                        hovered: runEncryptMouse.containsMouse
                        enabled: processRoot.canStartEncryption
                        onClicked: processRoot.triggerEncryption()
                        opacity: enabled ? 1.0 : (processRoot.passphraseMismatch ? 0.85 : 0.5)
                        tintColor: processRoot.passphraseMismatch
                                ? Theme.dangerBg
                                : (processRoot.canStartEncryption ? Theme.pqBadgeBg : "transparent")

                        Row {
                            anchors.centerIn: parent
                            spacing: 8

                            MatIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: processRoot.passphraseMismatch ? "error_outline" : "lock"
                                font.pixelSize: 18
                                color: processRoot.passphraseMismatch ? Theme.dangerHover : Theme.pqAccent
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                font.pixelSize: 13
                                font.bold: true
                                color: processRoot.passphraseMismatch ? Theme.dangerHover : Theme.textPrimary
                                text: {
                                    if (processRoot.passphraseMismatch) return "Passphrases Do Not Match"
                                    return processRoot.batchTarMode
                                        ? ("Bundle & Encrypt " + FileListModel.unencryptedCount + " File(s) to .tar.age")
                                        : ("Encrypt " + FileListModel.unencryptedCount + " File(s) One by One")
                                }
                            }
                        }

                            MouseArea {
                                id: runEncryptMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: processRoot.canStartEncryption ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                                enabled: processRoot.canStartEncryption
                                onClicked: processRoot.triggerEncryption()
                            }
                        }
                    }
                }
            }
        }

    // 4. Full-Window Blurred Frosted Glass Decryption Popup

    Popup {
        id: decryptPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(parent ? parent.width - 32 : 470, 470)
        height: decryptModalContent.implicitHeight + 44
        padding: 0
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        onOpened: {
            if (processRoot.decryptTargetCategory === "encrypted_password") {
                decryptPassphraseField.forceActiveFocus()
            } else {
                decryptKeySlider.forceActiveFocus()
            }
        }

        onClosed: {
            processRoot.decryptTargetPath = ""
            processRoot.decryptTargetName = ""
            processRoot.decryptTargetCategory = ""
            processRoot.decryptPassphraseInput = ""
            processRoot.decryptCustomKeyPath = ""
        }

        Shortcut {
            sequence: "Esc"
            enabled: decryptPopup.opened
            onActivated: processRoot.closeDecryptModal()
        }
        Shortcut {
            sequences: ["Return", "Enter", "Ctrl+Return", "Ctrl+Enter"]
            enabled: decryptPopup.opened && processRoot.canStartDecryption
            onActivated: processRoot.triggerDecryption()
        }
        Shortcut {
            sequences: [StandardKey.Open]
            enabled: decryptPopup.opened
                     && processRoot.decryptTargetCategory === "encrypted_key"
                     && processRoot.decryptKeyMode === "url"
            onActivated: decryptIdentityPicker.open()
        }

        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 150; easing.type: Easing.OutQuad }
                NumberAnimation { property: "scale"; from: 0.96; to: 1.0; duration: 150; easing.type: Easing.OutQuad }
            }
        }

        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 120; easing.type: Easing.InQuad }
                NumberAnimation { property: "scale"; from: 1.0; to: 0.96; duration: 120; easing.type: Easing.InQuad }
            }
        }

        // Full-Window Dim + Live Background Blur (masked to window's rounded corners)
        Overlay.modal: Item {
            readonly property real cornerRadius: Window.window && Window.window.visibility === Window.Maximized
                                                 ? 0 : Theme.radiusWindow

            // Rounded alpha mask matching main window corners
            Item {
                id: decryptBackdropMask
                anchors.fill: parent
                visible: false
                layer.enabled: true

                Rectangle {
                    anchors.fill: parent
                    radius: parent.parent.cornerRadius
                    color: "black"
                }
            }

            // Masked backdrop blur + dim
            Item {
                id: decryptBackdropContent
                anchors.fill: parent
                visible: false

                MultiEffect {
                    anchors.fill: parent
                    source: processRoot.Window.contentItem
                    blurEnabled: true
                    blur: 0.35
                    blurMax: 32
                    visible: source !== null
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0.06, 0.09, 0.16, 0.35)
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: decryptBackdropContent
                maskEnabled: true
                maskSource: decryptBackdropMask
            }
        }

        background: Item {
            Rectangle {
                id: decryptModalShadowSource
                anchors.fill: parent
                radius: Theme.radiusCard
                color: Theme.glassModalFill
                visible: false
            }

            MultiEffect {
                source: decryptModalShadowSource
                anchors.fill: decryptModalShadowSource
                shadowEnabled: true
                shadowColor: Theme.modalShadow
                shadowBlur: 0.85
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 12
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusCard
                color: Theme.glassModalFill
                border.color: Theme.specularTopLeft
                border.width: 1.25

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 1
                    height: parent.height * 0.45
                    radius: parent.radius - 1
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.45) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    }
                }
            }
        }

        contentItem: Item {
            Column {
                id: decryptModalContent
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 22
                spacing: 16

                // Header with Top-Right Close (X) Button
                Row {
                    width: parent.width
                    spacing: 12

                    Rectangle {
                        width: 40
                        height: 40
                        radius: 11
                        anchors.verticalCenter: parent.verticalCenter
                        color: processRoot.decryptTargetCategory === "encrypted_password"
                               ? Theme.pqBadgeBg
                               : Theme.x25519BadgeBg
                        border.color: processRoot.decryptTargetCategory === "encrypted_password"
                                      ? Theme.pqPillBorder
                                      : Theme.x25519PillBorder
                        border.width: 1

                        MatIcon {
                            anchors.centerIn: parent
                            text: processRoot.decryptTargetCategory === "encrypted_password"
                                  ? "password"
                                  : "vpn_key"
                            font.pixelSize: 21
                            color: processRoot.decryptTargetCategory === "encrypted_password"
                                   ? Theme.pqAccent
                                   : Theme.x25519Accent
                        }
                    }

                    Column {
                        width: parent.width - 96
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            width: parent.width
                            text: "Decrypt " + processRoot.decryptTargetName
                            font.pixelSize: 14
                            font.bold: true
                            color: Theme.textPrimary
                            elide: Text.ElideMiddle
                        }

                        Text {
                            width: parent.width
                            text: processRoot.decryptTargetCategory === "encrypted_password"
                                  ? "Passphrase-protected archive (PQ scrypt)"
                                  : "Key-protected archive (PQ / Legacy)"
                            font.pixelSize: 11
                            color: Theme.textMuted
                            elide: Text.ElideRight
                        }
                    }

                    GlassButton {
                        width: 32
                        height: 32
                        btnRadius: 9
                        anchors.verticalCenter: parent.verticalCenter
                        leveled: closeDecryptMouse.pressed
                        hovered: closeDecryptMouse.containsMouse
                        tintColor: closeDecryptMouse.containsMouse ? Theme.dangerBg : "transparent"
                        onClicked: processRoot.closeDecryptModal()

                        MatIcon {
                            anchors.centerIn: parent
                            text: "close"
                            font.pixelSize: 16
                            color: closeDecryptMouse.containsMouse ? Theme.dangerHover : Theme.textSubtle
                        }

                        MouseArea {
                            id: closeDecryptMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }
                }

                // Option A: Passphrase Prompt (Submits on Enter/Return)
                GlassInput {
                    id: decryptPassphraseField
                    width: parent.width
                    visible: processRoot.decryptTargetCategory === "encrypted_password"
                    echoMode: TextInput.Password
                    showPasswordToggle: true
                    placeholderText: "Enter decryption passphrase..."
                    text: processRoot.decryptPassphraseInput
                    onTextChanged: processRoot.decryptPassphraseInput = text
                    Keys.onReturnPressed: processRoot.triggerDecryption()
                    Keys.onEnterPressed: processRoot.triggerDecryption()
                }

                // Option B: Key-Protected Options (Glass Slider: Auto vs Specific Keyfile)
                Column {
                    width: parent.width
                    spacing: 12
                    visible: processRoot.decryptTargetCategory === "encrypted_key"

                    Rectangle {
                        id: decryptKeySlider
                        width: parent.width
                        height: 36
                        radius: 10
                        activeFocusOnTab: true
                        color: Theme.glassSurfaceSubtle
                        border.color: activeFocus ? Theme.borderFocus : Theme.specularTopLeft
                        border.width: activeFocus ? 1.5 : 1

                        Keys.onLeftPressed: processRoot.decryptKeyMode = "all_stored"
                        Keys.onRightPressed: processRoot.decryptKeyMode = "url"
                        Keys.onSpacePressed: {
                            processRoot.decryptKeyMode =
                                (processRoot.decryptKeyMode === "all_stored" ? "url" : "all_stored")
                        }

                        Rectangle {
                            width: (parent.width - 6) / 2
                            height: parent.height - 6
                            radius: 8
                            y: 3
                            x: processRoot.decryptKeyMode === "all_stored" ? 3 : (parent.width / 2)
                            color: Theme.glassSurfaceElevated
                            border.color: Theme.specularTopLeft
                            border.width: 1

                            Behavior on x {
                                NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                            }
                        }

                        Row {
                            anchors.fill: parent

                            Item {
                                width: parent.width / 2
                                height: parent.height

                                Text {
                                    anchors.centerIn: parent
                                    text: "Auto (Saved Keys)"
                                    font.pixelSize: 11
                                    font.bold: processRoot.decryptKeyMode === "all_stored"
                                    color: processRoot.decryptKeyMode === "all_stored"
                                           ? Theme.x25519Accent
                                           : Theme.textSubtle
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        decryptKeySlider.forceActiveFocus()
                                        processRoot.decryptKeyMode = "all_stored"
                                    }
                                }
                            }

                            Item {
                                width: parent.width / 2
                                height: parent.height

                                Text {
                                    anchors.centerIn: parent
                                    text: "Specific Keyfile"
                                    font.pixelSize: 11
                                    font.bold: processRoot.decryptKeyMode === "url"
                                    color: processRoot.decryptKeyMode === "url"
                                           ? Theme.x25519Accent
                                           : Theme.textSubtle
                                }

                                MouseArea {
                                    anchors.fill: parent
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: {
                                        decryptKeySlider.forceActiveFocus()
                                        processRoot.decryptKeyMode = "url"
                                    }
                                }
                            }
                        }
                    }

                    Text {
                        width: parent.width
                        visible: processRoot.decryptKeyMode === "all_stored"
                        wrapMode: Text.WordWrap
                        font.pixelSize: 11
                        color: Theme.textSecondary
                        text: "QuantEnc will test all available full identity keys from your Key Manager against this file."
                    }

                    Row {
                        width: parent.width
                        spacing: 8
                        visible: processRoot.decryptKeyMode === "url"

                        GlassInput {
                            width: parent.width - 92
                            height: 38
                            readOnly: true
                            text: processRoot.decryptCustomKeyPath
                            placeholderText: "Select private key file..."
                        }

                        GlassButton {
                            width: 84
                            height: 38
                            btnRadius: 9
                            leveled: browseDecryptKeyMouse.pressed
                            hovered: browseDecryptKeyMouse.containsMouse
                            onClicked: decryptIdentityPicker.open()

                            Text {
                                anchors.centerIn: parent
                                text: "Browse"
                                font.pixelSize: 12
                                font.bold: true
                                color: Theme.textPrimary
                            }

                            MouseArea {
                                id: browseDecryptKeyMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: parent.clicked()
                            }
                        }
                    }
                }

                // Full-Width Stretched Decrypt Now Button
                GlassButton {
                    width: parent.width
                    height: 42
                    btnRadius: 11
                    leveled: confirmDecryptMouse.pressed
                    hovered: confirmDecryptMouse.containsMouse
                    enabled: processRoot.canStartDecryption
                    opacity: enabled ? 1.0 : 0.5
                    onClicked: processRoot.triggerDecryption()
                    tintColor: processRoot.canStartDecryption
                               ? (processRoot.decryptTargetCategory === "encrypted_password"
                                  ? Theme.pqBadgeBg
                                  : Theme.x25519BadgeBg)
                               : "transparent"

                    Row {
                        anchors.centerIn: parent
                        spacing: 7

                        MatIcon {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "lock_open"
                            font.pixelSize: 17
                            color: processRoot.decryptTargetCategory === "encrypted_password"
                                   ? Theme.pqAccent
                                   : Theme.x25519Accent
                        }

                        Text {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "Decrypt Now"
                            font.pixelSize: 13
                            font.bold: true
                            color: processRoot.decryptTargetCategory === "encrypted_password"
                                   ? Theme.pqAccent
                                   : Theme.x25519Accent
                        }
                    }

                    MouseArea {
                        id: confirmDecryptMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: processRoot.canStartDecryption ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                        enabled: processRoot.canStartDecryption
                        onClicked: parent.clicked()
                    }
                }
            }
        }
    }

    // 4B. Full-Window Blurred Frosted Glass Password Generator Popup
    Popup {
        id: passwordGenPopup
        parent: Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(parent ? parent.width - 32 : 490, 490)
        height: passwordGenContent.implicitHeight + 44
        padding: 0
        modal: true
        focus: true
        closePolicy: Popup.CloseOnEscape | Popup.CloseOnPressOutside

        onClosed: {
            processRoot.generatedPassphrase = ""
            processRoot.genCopied = false
        }

        Shortcut {
            sequence: "Esc"
            enabled: passwordGenPopup.opened
            onActivated: passwordGenPopup.close()
        }
        Shortcut {
            sequences: ["Return", "Enter", "Ctrl+Return", "Ctrl+Enter"]
            enabled: passwordGenPopup.opened && processRoot.genCopied
            onActivated: processRoot.applyGeneratedPassphrase()
        }

        enter: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 0.0; to: 1.0; duration: 150; easing.type: Easing.OutQuad }
                NumberAnimation { property: "scale"; from: 0.96; to: 1.0; duration: 150; easing.type: Easing.OutQuad }
            }
        }

        exit: Transition {
            ParallelAnimation {
                NumberAnimation { property: "opacity"; from: 1.0; to: 0.0; duration: 120; easing.type: Easing.InQuad }
                NumberAnimation { property: "scale"; from: 1.0; to: 0.96; duration: 120; easing.type: Easing.InQuad }
            }
        }

        Overlay.modal: Item {
            readonly property real cornerRadius: Window.window && Window.window.visibility === Window.Maximized
                                                 ? 0 : Theme.radiusWindow

            Item {
                id: genBackdropMask
                anchors.fill: parent
                visible: false
                layer.enabled: true

                Rectangle {
                    anchors.fill: parent
                    radius: parent.parent.cornerRadius
                    color: "black"
                }
            }

            Item {
                id: genBackdropContent
                anchors.fill: parent
                visible: false

                MultiEffect {
                    anchors.fill: parent
                    source: processRoot.Window.contentItem
                    blurEnabled: true
                    blur: 0.35
                    blurMax: 32
                    visible: source !== null
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0.06, 0.09, 0.16, 0.35)
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: genBackdropContent
                maskEnabled: true
                maskSource: genBackdropMask
            }
        }

        background: Item {
            Rectangle {
                id: genModalShadowSource
                anchors.fill: parent
                radius: Theme.radiusCard
                color: Theme.glassModalFill
                visible: false
            }

            MultiEffect {
                source: genModalShadowSource
                anchors.fill: genModalShadowSource
                shadowEnabled: true
                shadowColor: Theme.modalShadow
                shadowBlur: 0.85
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 12
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusCard
                color: Theme.glassModalFill
                border.color: Theme.specularTopLeft
                border.width: 1.25

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 1
                    height: parent.height * 0.45
                    radius: parent.radius - 1
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.45) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    }
                }
            }
        }

        contentItem: Item {
            Column {
                id: passwordGenContent
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 22
                spacing: 14

                // Header (RowLayout prevents any overlap with Close button)
                RowLayout {
                    width: parent.width
                    spacing: 12

                    Rectangle {
                        Layout.preferredWidth: 40
                        Layout.preferredHeight: 40
                        Layout.alignment: Qt.AlignVCenter
                        radius: 11
                        color: Theme.pqBadgeBg
                        border.color: Theme.pqPillBorder
                        border.width: 1

                        MatIcon {
                            anchors.centerIn: parent
                            text: "enhanced_encryption"
                            font.pixelSize: 21
                            color: Theme.pqAccent
                        }
                    }

                    Column {
                        Layout.fillWidth: true
                        Layout.alignment: Qt.AlignVCenter
                        spacing: 2

                        Text {
                            width: parent.width
                            text: "Generate PQ Passphrase"
                            font.pixelSize: 14
                            font.bold: true
                            color: Theme.textPrimary
                            elide: Text.ElideRight
                        }

                        Text {
                            width: parent.width
                            text: processRoot.genWordMode
                                  ? "Post-quantum grade • ~129-bit diceware entropy"
                                  : "Post-quantum grade • ~174-bit character entropy"
                            font.pixelSize: 11
                            color: Theme.pqAccent
                            elide: Text.ElideRight
                        }
                    }

                    GlassButton {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        Layout.alignment: Qt.AlignVCenter
                        btnRadius: 9
                        leveled: closeGenMouse.pressed
                        hovered: closeGenMouse.containsMouse
                        tintColor: closeGenMouse.containsMouse ? Theme.dangerBg : "transparent"
                        onClicked: passwordGenPopup.close()

                        MatIcon {
                            anchors.centerIn: parent
                            text: "close"
                            font.pixelSize: 16
                            color: closeGenMouse.containsMouse ? Theme.dangerHover : Theme.textSubtle
                        }

                        MouseArea {
                            id: closeGenMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }
                }

                // Sliding Pill Toggle (exact match to packagingSlider)
                Rectangle {
                    id: genModeSlider
                    width: parent.width
                    height: 32
                    radius: 10
                    color: Theme.glassSurfaceSubtle
                    border.color: Theme.specularTopLeft
                    border.width: 1

                    Rectangle {
                        width: (parent.width - 6) / 2
                        height: parent.height - 6
                        radius: 8
                        y: 3
                        x: !processRoot.genWordMode ? 3 : (parent.width / 2)
                        color: Theme.glassSurfaceElevated
                        border.color: Theme.specularTopLeft
                        border.width: 1

                        Behavior on x {
                            NumberAnimation { duration: 150; easing.type: Easing.OutCubic }
                        }
                    }

                    Row {
                        anchors.fill: parent

                        Item {
                            width: parent.width / 2
                            height: parent.height

                            Text {
                                anchors.centerIn: parent
                                text: "28 Random Chars"
                                font.pixelSize: 11
                                font.bold: !processRoot.genWordMode
                                color: !processRoot.genWordMode ? Theme.pqAccent : Theme.textSubtle
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (processRoot.genWordMode) {
                                        processRoot.genWordMode = false
                                        processRoot.regeneratePassphrase()
                                    }
                                }
                            }
                        }

                        Item {
                            width: parent.width / 2
                            height: parent.height

                            Text {
                                anchors.centerIn: parent
                                text: "10 Diceware Words"
                                font.pixelSize: 11
                                font.bold: processRoot.genWordMode
                                color: processRoot.genWordMode ? Theme.pqAccent : Theme.textSubtle
                            }

                            MouseArea {
                                anchors.fill: parent
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (!processRoot.genWordMode) {
                                        processRoot.genWordMode = true
                                        processRoot.regeneratePassphrase()
                                    }
                                }
                            }
                        }
                    }
                }

                // Generated Passphrase Box + Regenerate Button
                Rectangle {
                    width: parent.width
                    height: 64
                    radius: 11
                    color: Theme.glassSurfaceSubtle
                    border.color: processRoot.genCopied ? Theme.successBorder : Theme.specularTopLeft
                    border.width: 1.25

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 12
                        anchors.rightMargin: 10
                        spacing: 8

                        TextEdit {
                            Layout.fillWidth: true
                            Layout.alignment: Qt.AlignVCenter
                            text: processRoot.generatedPassphrase
                            font.pixelSize: 13
                            font.bold: true
                            color: Theme.textPrimary
                            wrapMode: TextEdit.Wrap
                            readOnly: true
                            selectByMouse: true
                        }

                        GlassButton {
                            Layout.preferredWidth: 34
                            Layout.preferredHeight: 34
                            Layout.alignment: Qt.AlignVCenter
                            btnRadius: 9
                            leveled: regenMouse.pressed
                            hovered: regenMouse.containsMouse
                            onClicked: processRoot.regeneratePassphrase()

                            MatIcon {
                                anchors.centerIn: parent
                                text: "refresh"
                                font.pixelSize: 17
                                color: Theme.textSecondary
                            }

                            MouseArea {
                                id: regenMouse
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: parent.clicked()
                            }
                        }
                    }
                }

                // Mandatory Data-Loss Warning Box
                Rectangle {
                    width: parent.width
                    height: warningRow.implicitHeight + 20
                    radius: 10
                    color: Theme.dangerBg
                    border.color: Theme.dangerBorder
                    border.width: 1

                    Row {
                        id: warningRow
                        anchors.fill: parent
                        anchors.margins: 10
                        spacing: 10

                        MatIcon {
                            anchors.top: parent.top
                            anchors.topMargin: 1
                            text: "warning"
                            font.pixelSize: 18
                            color: Theme.dangerHover
                        }

                        Text {
                            width: parent.width - 28
                            wrapMode: Text.WordWrap
                            font.pixelSize: 11
                            lineHeight: 1.25
                            color: Theme.textPrimary
                            text: "Save this passphrase now. QuantEnc never stores it—if lost, your files cannot be recovered."
                        }
                    }
                }

                // Action Row: Step 1 Compulsory Copy -> Step 2 Apply
                Row {
                    width: parent.width
                    spacing: 8

                    GlassButton {
                        width: (parent.width - 8) / 2
                        height: 40
                        btnRadius: 11
                        leveled: copyGenMouse.pressed
                        hovered: copyGenMouse.containsMouse
                        tintColor: processRoot.genCopied ? Theme.successBg : Theme.x25519BadgeBg
                        onClicked: processRoot.copyGeneratedPassphrase()

                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            MatIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: processRoot.genCopied ? "check_circle" : "content_copy"
                                font.pixelSize: 16
                                color: processRoot.genCopied ? Theme.successText : Theme.x25519Accent
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: processRoot.genCopied ? "Copied!" : "1. Copy Passphrase"
                                font.pixelSize: 12
                                font.bold: true
                                color: processRoot.genCopied ? Theme.successText : Theme.x25519Accent
                            }
                        }

                        MouseArea {
                            id: copyGenMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: parent.clicked()
                        }
                    }

                    GlassButton {
                        width: (parent.width - 8) / 2
                        height: 40
                        btnRadius: 11
                        enabled: processRoot.genCopied
                        opacity: enabled ? 1.0 : 0.45
                        leveled: applyGenMouse.pressed
                        hovered: applyGenMouse.containsMouse
                        tintColor: enabled ? Theme.pqBadgeBg : "transparent"
                        onClicked: processRoot.applyGeneratedPassphrase()

                        Row {
                            anchors.centerIn: parent
                            spacing: 6

                            MatIcon {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "done_all"
                                font.pixelSize: 16
                                color: Theme.pqAccent
                            }

                            Text {
                                anchors.verticalCenter: parent.verticalCenter
                                text: "2. Use Passphrase"
                                font.pixelSize: 12
                                font.bold: true
                                color: Theme.pqAccent
                            }
                        }

                        MouseArea {
                            id: applyGenMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            enabled: processRoot.genCopied
                            cursorShape: enabled ? Qt.PointingHandCursor : Qt.ForbiddenCursor
                            onClicked: parent.clicked()
                        }
                    }
                }
            }
        }
    }

    // 5. Centered Blurred Error Card (150ms Hover-Grace Bridge for Selection/Copying)
    Item {
        id: rowErrorOverlay
        parent: Overlay.overlay
        anchors.fill: parent
        z: 90
        visible: opacity > 0.01
        opacity: processRoot.showRowErrorCard ? 1.0 : 0.0

        Behavior on opacity {
            NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
        }

        // Rounded Window Blur + Dim Backdrop (masked to window's rounded corners)
        Item {
            anchors.fill: parent
            readonly property real cornerRadius: Window.window && Window.window.visibility === Window.Maximized
                                                 ? 0 : Theme.radiusWindow

            Item {
                id: rowErrorBackdropMask
                anchors.fill: parent
                visible: false
                layer.enabled: true

                Rectangle {
                    anchors.fill: parent
                    radius: parent.parent.cornerRadius
                    color: "black"
                }
            }

            Item {
                id: rowErrorBackdropContent
                anchors.fill: parent
                visible: false

                MultiEffect {
                    anchors.fill: parent
                    source: processRoot.Window.contentItem
                    blurEnabled: true
                    blur: 0.45
                    blurMax: 32
                    visible: source !== null
                }

                Rectangle {
                    anchors.fill: parent
                    color: Qt.rgba(0.06, 0.09, 0.16, 0.28)
                }
            }

            MultiEffect {
                anchors.fill: parent
                source: rowErrorBackdropContent
                maskEnabled: true
                maskSource: rowErrorBackdropMask
            }
        }

        // Centered Frosted Glass Error Card
        Item {
            id: rowErrorCard
            width: Math.min(parent.width - 48, 420)
            height: rowErrorCardCol.implicitHeight + 44
            anchors.centerIn: parent
            scale: processRoot.showRowErrorCard ? 1.0 : 0.96

            Behavior on scale {
                NumberAnimation { duration: 150; easing.type: Easing.OutQuad }
            }

            HoverHandler {
                enabled: rowErrorOverlay.visible
                onHoveredChanged: {
                    if (hovered) {
                        errorHideTimer.stop()
                        processRoot.isErrorCardHovered = true
                    } else {
                        processRoot.isErrorCardHovered = false
                        errorHideTimer.restart()
                    }
                }
            }

            Rectangle {
                id: rowErrorShadowSource
                anchors.fill: parent
                radius: Theme.radiusCard
                color: Theme.glassModalFill
                visible: false
            }

            MultiEffect {
                source: rowErrorShadowSource
                anchors.fill: rowErrorShadowSource
                shadowEnabled: true
                shadowColor: Theme.modalShadow
                shadowBlur: 0.85
                shadowHorizontalOffset: 0
                shadowVerticalOffset: 12
            }

            Rectangle {
                anchors.fill: parent
                radius: Theme.radiusCard
                color: Theme.glassModalFill
                border.color: Theme.dangerBorder
                border.width: 1.25

                Rectangle {
                    anchors.top: parent.top
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 1
                    height: parent.height * 0.45
                    radius: parent.radius - 1
                    gradient: Gradient {
                        GradientStop { position: 0.0; color: Qt.rgba(1, 1, 1, 0.45) }
                        GradientStop { position: 1.0; color: Qt.rgba(1, 1, 1, 0.0) }
                    }
                }
            }

            Column {
                id: rowErrorCardCol
                anchors.top: parent.top
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.margins: 22
                spacing: 14

                Row {
                    width: parent.width
                    spacing: 12

                    Rectangle {
                        width: 40
                        height: 40
                        radius: 11
                        anchors.verticalCenter: parent.verticalCenter
                        color: Theme.dangerBg
                        border.color: Theme.dangerBorder
                        border.width: 1

                        MatIcon {
                            anchors.centerIn: parent
                            text: "error"
                            font.pixelSize: 22
                            color: Theme.dangerHover
                        }
                    }

                    Column {
                        width: parent.width - 52
                        anchors.verticalCenter: parent.verticalCenter
                        spacing: 2

                        Text {
                            width: parent.width
                            text: processRoot.hoveredErrorName
                            font.pixelSize: 14
                            font.bold: true
                            color: Theme.textPrimary
                            elide: Text.ElideMiddle
                        }

                        Text {
                            text: "Operation failed"
                            font.pixelSize: 11
                            color: Theme.dangerHover
                        }
                    }
                }

                // Selectable error text while cursor stays on the card
                TextEdit {
                    width: parent.width
                    text: processRoot.hoveredErrorText
                    font.pixelSize: 12
                    color: Theme.textSecondary
                    wrapMode: TextEdit.Wrap
                    readOnly: true
                    selectByMouse: true
                }
            }
        }
    }
}
