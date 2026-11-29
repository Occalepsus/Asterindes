import Asterindes 1.0

import QtQuick
import QtQuick.Layouts
import QtQuick.Controls
import QtCore

Flickable {
	id: resourcePreviewPanelRoot

	property int tagRevision: 0
	property var previewResource: {
		return tagRevision >= 0 && projectWindow.resourcesViewModel
			? projectWindow.resourcesViewModel.getResourceAtIndex(projectWindow.resourcesViewModel.selectedResourceIndex)
			: null
	}
	property bool hasValidSelection: projectWindow.resourcesViewModel && projectWindow.resourcesViewModel.selectedResourceIndex >= 0
	
	property int resourcePreviewHeight: previewResourceMaximumHeight
	readonly property int previewResourceMinimumHeight: 200
	readonly property int previewResourceMaximumHeight: resourcePreviewPanelRoot.height - resourcePreviewSizeDragHandle.height - resourceIconAndNameRow.height - resourceTags.height
		
	anchors.fill: parent
	clip: true
	
	contentWidth: width
	contentHeight: resourcePreviewColumn.implicitHeight
	boundsBehavior: Flickable.StopAtBounds
	
	ScrollBar.vertical: ScrollBar {
		policy: ScrollBar.AsNeeded
	}

	onPreviewResourceChanged: {
		// When changing the previewed resource, force focus to the panel
		resourcePreviewPanelRoot.forceActiveFocus()
	}
	
	function clampResourcePreviewHeight(pHeight) {
		return Math.min(
			Math.max(pHeight, previewResourceMinimumHeight),
			previewResourceMaximumHeight
		)
	}

	Component.onCompleted: {
		resourcePreviewHeight = clampResourcePreviewHeight(uiSettings.resourcePreviewHeight)
	}
	onHeightChanged: {
		resourcePreviewHeight = clampResourcePreviewHeight(uiSettings.resourcePreviewHeight)
	}

	Connections {
		target: projectWindow.resourcesViewModel
		function onSelectedResourceTagListChanged() {
			resourcePreviewPanelRoot.tagRevision++
			if (tagSelectionPopup.visible) {
				tagSelectionPopup.refreshTagSelectionData()
			}
		}
	}
	
	Settings {
		id: uiSettings
		category: "ResourcePreviewPanel"

		property int resourcePreviewHeight: resourcePreviewPanelRoot.previewResourceMinimumHeight
	}

	Column {
		id: resourcePreviewColumn

		//anchors.fill: parent
		anchors.left: parent.left
		anchors.right: parent.right
		anchors.top: parent.top

		visible: resourcePreviewPanelRoot.hasValidSelection

		// Resource preview display
		ResourceDisplayComponent {
			anchors.left: parent.left
			anchors.right: parent.right

			height: resourcePreviewPanelRoot.resourcePreviewHeight

			resource: resourcePreviewPanelRoot.previewResource
		}

		Item {
			id: resourcePreviewSizeDragHandle
			
			anchors.left: parent.left
			anchors.right: parent.right

			height: 5

			MouseArea {
				id: resourcePreviewSizeDragArea

				anchors.fill: parent
				
				cursorShape: Qt.SizeVerCursor
				
				drag.target: parent
				drag.axis: Drag.YAxis
				drag.minimumY: resourcePreviewPanelRoot.previewResourceMinimumHeight
				drag.maximumY: resourcePreviewPanelRoot.previewResourceMaximumHeight
			}

			onYChanged: {
				if (resourcePreviewSizeDragArea.drag.active) {
					const newHeight = resourcePreviewPanelRoot.clampResourcePreviewHeight(y)

					resourcePreviewPanelRoot.resourcePreviewHeight = newHeight
					uiSettings.resourcePreviewHeight = newHeight
				}
			}
		}

		// Resource type icon and name field
		RowLayout {
			id: resourceIconAndNameRow

			anchors.left: parent.left
			anchors.right: parent.right
				
			height: resourceNameField.height

			// Resource type icon
			Image {
				Layout.fillHeight: true
				Layout.preferredWidth: resourceNameField.height

				source: getIconSource()

				function getIconSource() {
					return resourcePreviewPanelRoot.previewResource.resourceType == ResourceRegistry.Image ? "qrc:/icons/image_resource_icon.svg"
						: resourcePreviewPanelRoot.previewResource.resourceType == ResourceRegistry.Video ? "qrc:/icons/video_resource_icon.svg"
						: "qrc:/icons/unknown_resource_icon.svg"
				}
			}

			// Resource name that is editable
			TextField {
				id: resourceNameField

				// Store the current resource text to set or reset input text
				property string resourceText: resourcePreviewPanelRoot.previewResource ? (resourcePreviewPanelRoot.previewResource.name || "") : ""

				Layout.fillWidth: true

				leftPadding: 5
				rightPadding: 5

				background.visible: activeFocus
				background.width: contentWidth + leftPadding + rightPadding

				placeholderText: "Nom affiché"

				onActiveFocusChanged: {
					if (activeFocus) {
						selectAll();
					}
					// Reset text if needed
					else {
						text = resourceText
					}
				}

				onAccepted: {
					if (projectWindow.resourcesViewModel && resourcePreviewPanelRoot.previewResource) {
						projectWindow.resourcesViewModel.renameResource(resourcePreviewPanelRoot.previewResource.resourceUrl, text)
					}
					focus = false;
				}

				Keys.onEscapePressed: function(event) {
					focus = false;
					text = resourceText
					event.accepted = true;
				}

				onResourceTextChanged: {
					text = resourceText
				}
			}
		}
		
		// The list of resource tags
		Item {
			id: resourceTags
			anchors.left: parent.left
			anchors.right: parent.right
			
			height: Math.max(24, tagsFlow.implicitHeight)

			onActiveFocusChanged: {
				if (activeFocus) {
					if (resourcePreviewPanelRoot.previewResource) {
						tagSelectionPopup.open()
					}
				}
				else {
					tagSelectionPopup.close()
				}
			}

			Keys.onEscapePressed: function(event) {
				focus = false;
				event.accepted = true;
			}

			Flow {
				id: tagsFlow
				anchors.left: parent.left
				anchors.right: parent.right
				spacing: 4

				Repeater {
					model: resourcePreviewPanelRoot.previewResource
						   ? resourcePreviewPanelRoot.previewResource.tagList
						   : []

					delegate: Rectangle {
						required property var modelData

						property int horPadding: 6
						property int vertPadding: 2

						implicitWidth: tagText.implicitWidth + horPadding * 2
						implicitHeight: tagText.implicitHeight + vertPadding * 2

						color: "#cccccc"
						radius: implicitHeight / 3

						Text {
							id: tagText

							anchors.centerIn: parent
							text: modelData
							color: "#000000"
						}
					}
				}
			}

			Text {
				anchors.left: parent.left
				anchors.verticalCenter: parent.verticalCenter
				
				visible: resourcePreviewPanelRoot.previewResource && resourcePreviewPanelRoot.previewResource.tagList !== undefined && resourcePreviewPanelRoot.previewResource.tagList.length === 0

				text: "No tags yet, click here to add..."
				color: "#333333"
			}
			
			TapHandler {
				acceptedButtons: Qt.LeftButton

				onTapped: {
					resourceTags.forceActiveFocus()
					if (resourcePreviewPanelRoot.previewResource) {
						tagSelectionPopup.open()
					}
				}
			}

			Popup {
				id: tagSelectionPopup
				parent: resourceTags
				x: 0
				y: resourceTags.height

				width: 200
				height: 300
				
				function refreshTagSelectionData() {
					if (!projectWindow.resourcesViewModel) {
						return
					}
					
					tagSelectionList.selectedTagList = resourcePreviewPanelRoot.previewResource
						? resourcePreviewPanelRoot.previewResource.tagList
						: []
					tagSelectionList.allTagList = projectWindow.resourcesViewModel.getAllResourceTags()
				}
				   
				onOpened: {
					refreshTagSelectionData()
					tagSelectionList.mClearSearch()
				}

				TagSelectionList {
					id: tagSelectionList
					allTagList: projectWindow.resourcesViewModel ? projectWindow.resourcesViewModel.getAllResourceTags() : []
					selectedTagList: resourcePreviewPanelRoot.previewResource ? resourcePreviewPanelRoot.previewResource.tagList : []

					canCreateNewTag: true

					onTagSelected: function(pTag, pIsSelected) {
						if (projectWindow.resourcesViewModel && resourcePreviewPanelRoot.previewResource) {
							projectWindow.resourcesViewModel.setResourceTag(resourcePreviewPanelRoot.previewResource.resourceUrl, pTag, pIsSelected)
						}
						tagSelectionPopup.refreshTagSelectionData();
					}
				}
			}
		}

		// The resource url
		Text {
			anchors.left: parent.left
			anchors.right: parent.right

			elide: Text.ElideMiddle

			text: resourcePreviewPanelRoot.previewResource ? removeFileScheme(resourcePreviewPanelRoot.previewResource.resourceUrl.toString()) : ""

			function removeFileScheme(dir) {
				const scheme = "file:///"
				let res = dir;
				if (dir.startsWith(scheme)) {
					res = dir.substring(scheme.length, dir.length)
				}
				return res;
			}

			MouseArea {
				anchors.fill: parent
				hoverEnabled: true
				ToolTip.delay: 300
				ToolTip.visible: containsMouse
				ToolTip.text: parent.text
			}
		}
	}
	
	// Placeholder when nothing is selected
	Text {
		anchors.centerIn: parent
		visible: !resourcePreviewPanelRoot.hasValidSelection
		text: "No resource selected"
		color: "#888888"
	}

	ContextMenu.menu: Menu {
		MenuItem {
			text: qsTr("Broadcast")
			onTriggered: {
				if (projectWindow.projectViewModel && resourcePreviewPanelRoot.hasValidSelection) {
					projectWindow.projectViewModel.setBroadcastedResourceUrl(resourcePreviewPanelRoot.previewResource.resourceUrl)
				}
			}
		}
		MenuItem {
			text: qsTr("Rename")
			onTriggered: {
				resourceNameField.forceActiveFocus()
			}
		}
		MenuItem {
			text: qsTr("Delete")
			onTriggered: {
				if (projectWindow.resourcesViewModel && resourcePreviewPanelRoot.hasValidSelection) {
					projectWindow.resourcesViewModel.removeResources([resourcePreviewPanelRoot.previewResource.resourceUrl])
				}
			}
		}
	}
}