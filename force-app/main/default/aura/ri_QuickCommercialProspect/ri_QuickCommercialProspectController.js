({
    init: function (component) {
        var flow = component.find("quickCommercialProspect");

        // Check if the trigger_source variable is empty or null
        var triggerSource = component.get("v.trigger_source");
        if (!triggerSource) {
            var inputVariables = [
                {
                    name: "trigger_source",
                    type: "String",
                    value: "QuickCreate_global"
                }
            ];
            flow.startFlow("Veruna_Commercial_Track", inputVariables);
        } else {
            flow.startFlow("Veruna_Commercial_Track");
        }
    },
    statusChange: function (cmp, event) {
        if (event.getParam('status') === "FINISHED") {
            var toastEvent = $A.get("e.force:showToast");
            toastEvent.setParams({
                "title": "Success!",
                "variant": "success",
                "message": "The Commercial Account has been saved successfully."
            });
            toastEvent.fire();
            $A.get("e.force:closeQuickAction").fire();
        }
    }
})
