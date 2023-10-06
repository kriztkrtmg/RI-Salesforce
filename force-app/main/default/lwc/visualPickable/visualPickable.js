import {LightningElement, api} from "lwc";

export default class VisualPickable extends LightningElement {
    
    @api
    item;
    @api
    label;
    isSelected = false;
    @api
    get selected(){
        return this.isSelected;
    }
    set selected(value){
        this.isSelected = value;
    }
    
    dispatchSelection() {
        this.isSelected = !this.isSelected;
        this.dispatchEvent(new CustomEvent('selected', {detail: {item: this.item, selected: this.isSelected}}));
    }
    
    /* 
    -->ELEMENT ORDERING<-- 
        //@api vars 
        //getters/setters 
        //public 
        //_private 
        //@wire 
        //@api methods 
        constructor() { super(); } 
        connectedCallback() {} 
        renderedCallback() {} 
        disconnectedCallback() {} 
        //handlerFunctions 
        //regularFunctions 
        //_privateFunctions 
    */
}