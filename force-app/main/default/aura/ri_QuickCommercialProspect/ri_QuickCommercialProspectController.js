({
    init: function (component) {
        // Find the component whose aura:id is "flowData"
        var flow = component.find("quickCommercialProspect");
        // In that component, start your flow. Reference the flow’s Unique Name.
        flow.startFlow("Veruna_Commercial_Track");
    },
})