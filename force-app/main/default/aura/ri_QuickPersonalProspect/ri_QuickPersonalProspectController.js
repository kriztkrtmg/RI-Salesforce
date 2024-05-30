({
    init: function (component) {
        var flow = component.find("quickPersonalProspect");
        flow.startFlow("Veruna_Personal_Track");
    },
    statusChange: function (cmp, event) {
        if (event.getParam('status') === "FINISHED") {
            var toastEvent = $A.get("e.force:showToast");
            toastEvent.setParams({
                "title": "Success!",
                "variant": "success",
                "message": "The Personal Account has been saved successfully."
            });
            toastEvent.fire();
            $A.get("e.force:closeQuickAction").fire();
        }
    }
})