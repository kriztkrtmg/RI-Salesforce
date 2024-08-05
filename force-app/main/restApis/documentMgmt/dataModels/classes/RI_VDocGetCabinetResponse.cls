/**
 * @description       : Data Model for VDoc Get Cabinet Response
 * @author            : ArijeetC
 * @group             :
 * @last modified on  : 07-10-2024
 **/
@SuppressWarnings('PMD.ExcessiveParameterList')
public without sharing class RI_VDocGetCabinetResponse extends RI_VDocApiResponse {
	public String cabinetId { get; set; }
	public String cabinetTitle { get; set; }
	public String path { get; set; }
	public String status { get; set; }
	public String filecabinetId { get; set; }

	public RI_VDocGetCabinetResponse(String message, Integer statusCode) {
		super(message, statusCode);
	}

	public RI_VDocGetCabinetResponse(
		String cabinetId,
		String cabinetTitle,
		String path,
		String status,
		String filecabinetId,
		String message,
		Integer statusCode
	) {
		super(message, statusCode);
		this.cabinetId = cabinetId;
		this.cabinetTitle = cabinetTitle;
		this.path = path;
		this.status = status;
		this.filecabinetId = filecabinetId;
	}
}

    public RI_VDocGetCabinetResponse(String cabinetId, String cabinetTitle, String path
            , String status, String filecabinetId, String message, Integer statusCode) {
        super(message, statusCode);
        this.cabinetId = cabinetId;
        this.cabinetTitle = cabinetTitle;
        this.path = path;
        this.status = status;
        this.filecabinetId = filecabinetId;
    }
}