import QtQuick
import QtQml
import io.thp.pyotherside 1.5

Rectangle {
    color: 'black'
    width: 400
    height: 400

    ListView {
        anchors.fill: parent

        model: ListModel {
            id: listModel
        }

        delegate: Text {
            text: name
            color: 'white'
        }
    }

    Python {
        id: py

        Component.onCompleted: {
            // Add the current directory to the import path
            addImportPath("C:/Users/demlabs/Downloads/test2/test/test");

            // Try to import the module
            importModule('requestCLI', function () {
                console.log("Module imported successfully");
                py.call('requestCLI.exampleRequest', [], function(result) {
                    console.log("Function result:", result);
                    if (result && result.length) {
                        for (var i=0; i<result.length; i++) {
                            listModel.append({'name': result[i]});
                        }
                    } else {
                        listModel.append({'name': 'No data received', 'team': 'red'});
                    }
                });
            });
        }
    }
}
