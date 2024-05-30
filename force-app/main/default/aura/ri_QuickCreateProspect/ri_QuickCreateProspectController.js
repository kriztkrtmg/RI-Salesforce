({
    init: function (component) {
        var flow = component.find("quickQuote");
        flow.startFlow("QuickCreate_Home_Flow");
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