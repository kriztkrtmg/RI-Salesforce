({
    init: function (component) {
        // Find the component whose aura:id is "flowData"
        var flow = component.find("quickPersonalProspect");
        // In that component, start your flow. Reference the flow’s Unique Name.
        flow.startFlow("Veruna_Personal_Track");
    },
})