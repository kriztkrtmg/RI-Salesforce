({
    init: function (component) {
        var flow = component.find("quickCommercialProspect");
        flow.startFlow("Veruna_Commercial_Track");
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