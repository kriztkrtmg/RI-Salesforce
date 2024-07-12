({
    init: function (component) {
        var flow = component.find("quickQuote");

        // Check if the trigger_source variable is empty or null
        var triggerSource = component.get("v.trigger_source");
        if (!triggerSource) {
            var inputVariables = [
                {
                    name: "trigger_source",
                    type: "String",
                    value: "QuickCreate_utility"
                }
            ];
            flow.startFlow("QuickCreate_Home_Flow", inputVariables);
        } else {
            flow.startFlow("QuickCreate_Home_Flow");
        }
    },
    statusChange: function (cmp, event) {
        if (event.getParam('status') === "FINISHED") {
            var toastEvent = $A.get("e.force:showToast");
            toastEvent.setParams({
                "title": "Success!",
                "variant": "success",
                "message": "The Account has been saved successfully."
            });
            toastEvent.fire();
            var utilityBar = cmp.find("ub");
            utilityBar.minimizeUtility();
        }
    }
})
