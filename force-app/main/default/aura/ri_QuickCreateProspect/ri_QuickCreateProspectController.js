({
    init: function (component) {
        // Find the component whose aura:id is "flowData"
        var flow = component.find("quickQuote");
        // In that component, start your flow. Reference the flow’s Unique Name.
        flow.startFlow("QuickCreate_Home_Flow");
    },
})