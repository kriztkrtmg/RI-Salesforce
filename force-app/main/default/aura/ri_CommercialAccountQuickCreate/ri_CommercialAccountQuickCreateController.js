({
    handleAccountCreated: function(component, event) {
        var accountId = event.getParam('accountId');

        // Close the quick action modal
        $A.get("e.force:closeQuickAction").fire();

        // Navigate to the new account record
        var navEvt = $A.get("e.force:navigateToSObject");
        navEvt.setParams({
            "recordId": accountId,
            "slideDevName": "detail"
        });
        navEvt.fire();

        // Refresh the view
        $A.get("e.force:refreshView").fire();
    },

    handleCancel: function(component, event) {
        // Close the quick action modal
        $A.get("e.force:closeQuickAction").fire();
    },

    handleSelectDuplicate: function(component, event) {
        var accountId = event.getParam('accountId');

        // Close the quick action modal
        $A.get("e.force:closeQuickAction").fire();

        // Navigate to the selected account
        var navEvt = $A.get("e.force:navigateToSObject");
        navEvt.setParams({
            "recordId": accountId,
            "slideDevName": "detail"
        });
        navEvt.fire();
    }
})
