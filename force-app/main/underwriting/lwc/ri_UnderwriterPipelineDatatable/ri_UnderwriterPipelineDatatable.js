import LightningDatatable from 'lightning/datatable';
import customActionCell from './ri_UnderwriterPipelineActionCell.html';

export default class RI_UnderwriterPipelineDatatable extends LightningDatatable {
	static customTypes = {
		customAction: {
			template: customActionCell,
			standardCellLayout: true,
			typeAttributes: ['rowId', 'actionLabel']
		}
	};
}