({
    handleSubmit: function (component, event, helper) {
    },

    handleSuccess: function (component, event, helper) {

        var recordName = event.getParams().response.fields.Name.value;
        var toastMessage = "Your request has been saved successfully with the ticket " + recordName;

        var toastEvent = $A.get("e.force:showToast");
        toastEvent.setParams({
            "title": "Success!",
            "variant": "success",
            "mode": "sticky",
            "message": toastMessage,
            "type": "success"
        });
        toastEvent.fire();

        var utilityAPI = component.find("ub");
        utilityAPI.minimizeUtility();
    },

    handleError: function (component, event, helper) {
        var errors = event.getParams().error;
        console.error(errors);
    }
})
