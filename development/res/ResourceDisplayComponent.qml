import Asterindes 1.0

import QtQuick

import QtQml.Models

import QtMultimedia

pragma ComponentBehavior: Bound

Item {
	id: resourceDisplayComponentRoot
	required property var resource
	
	// The ratio of the displayed resource x/y
	property double resourceRatio : 1

	onResourceChanged: resourceRatio = 1.0

    implicitWidth: loader.item ? loader.item.implicitWidth : 0
    implicitHeight: loader.item ? loader.item.implicitHeight : 0
	
	Loader {
		id: loader
		anchors.fill: parent

		sourceComponent: resourceDisplayComponentRoot.resource && resourceDisplayComponentRoot.resource.resourceType === ResourceRegistry.Image ? imagePreview
						: resourceDisplayComponentRoot.resource && resourceDisplayComponentRoot.resource.resourceType === ResourceRegistry.Video ? videoPreview
						: null

		Component {
			id: imagePreview

			Image {
				anchors.fill: parent
				
				fillMode: Image.PreserveAspectFit
				asynchronous: true
				
				source: resourceDisplayComponentRoot.resource ? (resourceDisplayComponentRoot.resource.resourceUrl || "") : ""

				function updateRatio() {
					if (status === Image.Ready && implicitWidth > 0 && implicitHeight > 0) {
						resourceDisplayComponentRoot.resourceRatio = implicitWidth / implicitHeight
					}
				}
				
				onImplicitWidthChanged: updateRatio()
				onImplicitHeightChanged: updateRatio()
			}
		}

		Component {
			id: videoPreview
			
			Video {
				fillMode: VideoOutput.PreserveAspectFit

				autoPlay: true
				loops: MediaPlayer.Infinite
				source: resourceDisplayComponentRoot.resource ? (resourceDisplayComponentRoot.resource.resourceUrl || "") : ""

				function updateRatio() {
					if (implicitWidth > 0 && implicitHeight > 0) {
						resourceDisplayComponentRoot.resourceRatio = implicitWidth / implicitHeight
					}
				}
				
				onImplicitWidthChanged: updateRatio()
				onImplicitHeightChanged: updateRatio()
			}
		}
	}
}
