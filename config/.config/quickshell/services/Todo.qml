pragma Singleton
pragma ComponentBehavior: Bound

import "root:/modules/common"
import Quickshell
import Quickshell.Io
import QtQuick

/**
 * To-do list manager.
 * Done tasks stay visible (checked) until the next boot; then they disappear.
 */
Singleton {
    id: root
    property string filePath: Directories.todoPath
    property string bootId: ""
    property var list: []

    function persist() {
        todoFileView.setText(JSON.stringify(root.list, null, 2))
    }

    function pruneDoneForBoot() {
        if (!root.bootId)
            return;
        const filtered = root.list.filter(item => !item.done || item.doneBootId === root.bootId);
        if (filtered.length !== root.list.length) {
            root.list = filtered;
            persist();
        }
    }

    function addItem(item) {
        const next = root.list.slice();
        next.push(item);
        root.list = next;
        persist();
    }

    function addTask(desc) {
        addItem({
            "content": desc,
            "done": false
        });
    }

    function renameTask(index, desc) {
        if (index < 0 || index >= root.list.length)
            return;
        const next = root.list.slice();
        next[index] = Object.assign({}, next[index], {"content": desc});
        root.list = next;
        persist();
    }

    function markDone(index) {
        if (index < 0 || index >= root.list.length)
            return;
        const next = root.list.slice();
        next[index] = Object.assign({}, next[index], {
            "done": true,
            "doneBootId": root.bootId
        });
        root.list = next;
        persist();
    }

    function markUnfinished(index) {
        if (index < 0 || index >= root.list.length)
            return;
        const next = root.list.slice();
        const item = Object.assign({}, next[index], {"done": false});
        delete item.doneBootId;
        next[index] = item;
        root.list = next;
        persist();
    }

    function deleteItem(index) {
        if (index < 0 || index >= root.list.length)
            return;
        const next = root.list.slice();
        next.splice(index, 1);
        root.list = next;
        persist();
    }

    function refresh() {
        todoFileView.reload();
    }

    Component.onCompleted: {
        refresh();
    }

    FileView {
        id: bootIdFile
        path: "/proc/sys/kernel/random/boot_id"
        onLoaded: {
            root.bootId = bootIdFile.text().trim();
            root.pruneDoneForBoot();
        }
    }

    FileView {
        id: todoFileView
        path: root.filePath
        onLoaded: {
            const fileContents = todoFileView.text();
            root.list = fileContents.trim().length > 0 ? JSON.parse(fileContents) : [];
            root.pruneDoneForBoot();
            console.log("[To Do] File loaded")
        }
        onLoadFailed: (error) => {
            if (error == FileViewError.FileNotFound) {
                console.log("[To Do] File not found, creating new file.")
                root.list = []
                root.persist()
            } else {
                console.log("[To Do] Error loading file: " + error)
            }
        }
    }
}
