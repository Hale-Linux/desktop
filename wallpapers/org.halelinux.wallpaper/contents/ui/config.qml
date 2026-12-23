/*
    The two things that can be chosen about the sky.
*/
import QtQuick
import QtQuick.Controls as QQC2
import org.halelinux.desktop as Hale
import org.kde.kirigami as Kirigami

Kirigami.FormLayout {
    id: form

    property string cfg_Mood
    property alias cfg_ShowState: state.checked
    property alias formLayout: form

    QQC2.ComboBox {
        Kirigami.FormData.label: Hale.Words.say("Gökyüzü:", "Sky:")
        textRole: "text"
        valueRole: "value"
        model: [
            { value: "auto", text: Hale.Words.say("Günün saatine göre", "By the time of day") },
            { value: "night", text: Hale.Words.say("Hep gece", "Always night") },
            { value: "day", text: Hale.Words.say("Hep gündüz", "Always day") }
        ]
        currentIndex: Math.max(0, model.findIndex(entry => entry.value === form.cfg_Mood))
        onActivated: form.cfg_Mood = currentValue
    }
    QQC2.CheckBox {
        id: state
        text: Hale.Words.say("Halka, Memo’nun ne yaptığını göstersin", "The ring shows what Memo is doing")
    }
}
