Macro "Assignment" (out_path, vtm_map, forecast, period, dist_coeffs, conv)

	RunMacro("TCB Init")
	
	om7 = OpenMap(vtm_map, { })

	//Get necessary info on TAZ layer
	taz_layer_info = GetLayerInfo("Vermont TAZs")
	
	main_path = SplitPath(dist_coeffs)
	input_dir = main_path[1] + main_path[2] + "Input Files\\"
	
	//Base-year assigment
	
	if forecast = 0 then do

		//Get a handle on the Gravity output matrix and create the currency to use for the assignment

		gravity_out = OpenMatrix(out_path + "\\Gravity_Raw.mtx", )
		nodeid_mc_array = CreateMatrixCurrencies(gravity_out, "Row ID's", "Col ID's",)

		//Open the necessary GIS and network files

		link_layer_info = GetLayerInfo("VT Region Links")
		link_path = SplitPath(link_layer_info[10])
		
		SetMapNetworkFileName(om7, input_dir + "by_net.net")

		//Run the MMA assignment
		Opts = null
		Opts.Input.Database = link_layer_info[10]
		Opts.Input.Network = input_dir + "by_net.net"
		Opts.Input.[OD Matrix Currency] = nodeid_mc_array.[HBW_SD]
		Opts.Input.[Exclusion Link Sets] = {{link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Trucks", "Select * where NoTrucks = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}}
		Opts.Field.[Turn Attributes] = {, }
		Opts.Field.[Class Names] = {"TRUCK_VTs", "PassCar_VTs"}
		Opts.Field.[Operating Cost Fields] = {"None", "None"}
		Opts.Field.[PCE Fields] = {"None", "None"}
		Opts.Field.[VDF Fld Names] = {"FF_Time", "Daily_Cap", "Alpha", "Beta", "None"}
		Opts.Global.[Load Method] = "UE"
		Opts.Global.[Loading Multiplier] = 1
		Opts.Global.Convergence = conv
		Opts.Global.Iterations = 500
		Opts.Global.[Number of Classes] = 2
		Opts.Global.[Class PCEs] = {1, 1}
		Opts.Global.[Class VOIs] = {1, 1}
		Opts.Global.[VDF DLL] = "bpr.vdf"
		Opts.Global.[VDF Defaults] = {, , 0.15, 4, 0}
		Opts.Output.[Flow Table] = out_path + "\\MMA_LinkFlow.bin"
		Opts.Output.[Iteration Log] = out_path + "\\MMA_IterationLog.bin"

		ret_value_mma = RunMacro("TCB Run Procedure", "MMA", Opts, &Ret)

		//Open Link Flow Table and join it to the link layer table

		FlowView  = OpenTable("Flow View", "FFB", {out_path + "\\MMA_LinkFlow.bin"})
		FinalView = JoinViews("Final View", link_layer_info[11] + "." + "ID", FlowView + "." + "ID1",)
		
		by_net_handle = ReadNetwork(input_dir + "by_net.net")
		SelectFromNetwork("BY Links", "Several", by_net_handle, {{"Include", "All"}})
		
		//Clear the fill-able fields in the line layer
		Opts = null
		Opts.Input.[Dataview Set] = {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], }
		Opts.Global.Fields = {"Tot_Flow2010","AB_Flow2010","BA_Flow2010","Tot_Flow2015","AB_Flow2015","BA_Flow2015"}
		Opts.Global.Method = "Value"
		Opts.Global.Parameter = null
		ret_value_filldat1 = RunMacro("TCB Run Operation", "Fill Dataview", Opts)
		
		//Fill the flow fields in the link layer
		Opts = null
		Opts.Input.[Dataview Set] = {{link_layer_info[10] + "|" + link_layer_info[11], "Flow View", {"ID"}, {"ID1"}}, "Final View"}
		Opts.Global.Fields = {link_layer_info[11] + ".Tot_Flow2010", link_layer_info[11] + ".AB_Flow2010", link_layer_info[11] + ".BA_Flow2010"}
		Opts.Global.Method = "Formula"
		Opts.Global.Parameter = {"[Flow View].Tot_Flow", "[Flow View].AB_Flow", "[Flow View].BA_Flow"}
		ret_value_filldat5 = RunMacro("TCB Run Operation", "Fill Dataview", Opts, &Ret)

		//Calculate the squared errors (SEs) and RMSPEs

		//Create RMSPE Selection Sets, limited to those links that have a traffic count, and whose flow is greater than flowmin
		
		//INPUT - set flowmin to limit the number of links used in the RMSPE calculation (0 is ideal)
		flowmin = 500
		flowmin_str = R2S(flowmin)

		//Selection sets for the Full set of links
		qryboth_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("Both RMSPE Set", "Several", qryboth_RMSPE)
		qryABonly_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2010 > " + flowmin_str
		SelectByQuery("AB Only RMSPE Set", "Several", qryABonly_RMSPE)
		qryBAonly_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and [2010_AB_AADT] = null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("BA Only RMSPE Set", "Several", qryBAonly_RMSPE)

		//Selection sets for the internal-external links
		qryboth_RMSPE_IE = "Select * where [Int_Ext Link] = 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("Both IE RMSPE Set", "Several", qryboth_RMSPE_IE)
		qryABonly_RMSPE_IE = "Select * where [Int_Ext Link] = 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2010 > " + flowmin_str
		SelectByQuery("AB Only IE RMSPE Set", "Several", qryABonly_RMSPE_IE)
		qryBAonly_RMSPE_IE = "Select * where [Int_Ext Link] = 1 and ValidforRMSPE = 1 and [2010_AB_AADT] = null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("BA Only IE RMSPE Set", "Several", qryBAonly_RMSPE_IE)

		//Selection sets for AOT Functional Class 1
		qryboth_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("Both 1 RMSPE Set", "Several", qryboth_RMSPE_1)
		qryABonly_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2010 > " + flowmin_str
		SelectByQuery("AB Only 1 RMSPE Set", "Several", qryABonly_RMSPE_1)
		qryBAonly_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] = null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("BA Only 1 RMSPE Set", "Several", qryBAonly_RMSPE_1)

		//Selection sets for AOT Functional Class 2
		qryboth_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("Both 2 RMSPE Set", "Several", qryboth_RMSPE_2)
		qryABonly_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2010 > " + flowmin_str
		SelectByQuery("AB Only 2 RMSPE Set", "Several", qryABonly_RMSPE_2)
		qryBAonly_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] = null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("BA Only 2 RMSPE Set", "Several", qryBAonly_RMSPE_2)

		//Selection sets for AOT Functional Class 3
		qryboth_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("Both 3 RMSPE Set", "Several", qryboth_RMSPE_3)
		qryABonly_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2010 > " + flowmin_str
		SelectByQuery("AB Only 3 RMSPE Set", "Several", qryABonly_RMSPE_3)
		qryBAonly_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] = null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("BA Only 3 RMSPE Set", "Several", qryBAonly_RMSPE_3)

		//Selection sets for AOT Functional Class 30
		qryboth_RMSPE_30 = "Select * where [AOT_Func_Class] > 29 and [AOT_Func_Class] < 40 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("Both 30 RMSPE Set", "Several", qryboth_RMSPE_30)

		//Selection sets for AOT Functional Class 40
		qryboth_RMSPE_40 = "Select * where [AOT_Func_Class] > 39 and [AOT_Func_Class] < 50 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("Both 40 RMSPE Set", "Several", qryboth_RMSPE_40)

		//Selection sets for AOT Functional Class 50+
		qryboth_RMSPE_50 = "Select * where [AOT_Func_Class] > 49 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2010_AB_AADT] <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2010 > " + flowmin_str
		SelectByQuery("Both 50 RMSPE Set", "Several", qryboth_RMSPE_50)

		n_both = GetSetCount("Both RMSPE Set")
		n_AB_only = GetSetCount("AB Only RMSPE Set")
		n_BA_only = GetSetCount("BA Only RMSPE Set")

		//n_both_ie = GetSetCount("Both IE RMSPE Set")
		//n_AB_only_ie = GetSetCount("AB Only IE RMSPE Set")
		//n_BA_only_ie = GetSetCount("BA Only IE RMSPE Set")

		n_both_1 = GetSetCount("Both 1 RMSPE Set")
		n_AB_only_1 = GetSetCount("AB Only 1 RMSPE Set")
		n_BA_only_1 = GetSetCount("BA Only 1 RMSPE Set")
		n_both_2 = GetSetCount("Both 2 RMSPE Set")
		n_AB_only_2 = GetSetCount("AB Only 2 RMSPE Set")
		n_BA_only_2 = GetSetCount("BA Only 2 RMSPE Set")
		n_both_3 = GetSetCount("Both 3 RMSPE Set")
		n_AB_only_3 = GetSetCount("AB Only 3 RMSPE Set")
		n_BA_only_3 = GetSetCount("BA Only 3 RMSPE Set")
		n_both_30 = GetSetCount("Both 30 RMSPE Set")
		n_both_40 = GetSetCount("Both 40 RMSPE Set")
		n_both_50 = GetSetCount("Both 50 RMSPE Set")

		//Get vectors for AADT fields for the Full set
		Both_AADT_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		Both_AADT_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)
		ABonly_AADT_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		BAonly_AADT_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)

		//Get vectors for flow fields for the Full set
		Both_Flow_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		Both_Flow_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[BA_Flow2010]",)
		ABonly_Flow_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		BAonly_Flow_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links].[BA_Flow2010]",)

		//Get vectors for AADT fields for IE links
		//Both_AADT_vecAB_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		//Both_AADT_vecBA_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)
		//ABonly_AADT_vec_IE = GetDataVector(link_layer_info[11] + "|AB Only IE RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		//BAonly_AADT_vec_IE = GetDataVector(link_layer_info[11] + "|BA Only IE RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)

		//Get vectors for flow fields for IE links
		//Both_Flow_vecAB_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		//Both_Flow_vecBA_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[BA_Flow2010]",)
		//ABonly_Flow_vec_IE = GetDataVector(link_layer_info[11] + "|AB Only IE RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		//BAonly_Flow_vec_IE = GetDataVector(link_layer_info[11] + "|BA Only IE RMSPE Set", "[VT Region Links].[BA_Flow2010]",)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 1
		Both_AADT_vecAB_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		Both_AADT_vecBA_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)
		ABonly_AADT_vec_1 = GetDataVector(link_layer_info[11] + "|AB Only 1 RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		BAonly_AADT_vec_1 = GetDataVector(link_layer_info[11] + "|BA Only 1 RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)

		//Get vectors for both flow fields for Internal links with AOT Functiona Class = 1
		Both_Flow_vecAB_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		Both_Flow_vecBA_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[BA_Flow2010]",)
		ABonly_Flow_vec_1 = GetDataVector(link_layer_info[11] + "|AB Only 1 RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		BAonly_Flow_vec_1 = GetDataVector(link_layer_info[11] + "|BA Only 1 RMSPE Set", "[VT Region Links].[BA_Flow2010]",)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 2
		Both_AADT_vecAB_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		Both_AADT_vecBA_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)
		ABonly_AADT_vec_2 = GetDataVector(link_layer_info[11] + "|AB Only 2 RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		BAonly_AADT_vec_2 = GetDataVector(link_layer_info[11] + "|BA Only 2 RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 2
		Both_Flow_vecAB_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		Both_Flow_vecBA_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[BA_Flow2010]",)
		ABonly_Flow_vec_2 = GetDataVector(link_layer_info[11] + "|AB Only 2 RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		BAonly_Flow_vec_2 = GetDataVector(link_layer_info[11] + "|BA Only 2 RMSPE Set", "[VT Region Links].[BA_Flow2010]",)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 3
		Both_AADT_vecAB_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		Both_AADT_vecBA_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)
		ABonly_AADT_vec_3 = GetDataVector(link_layer_info[11] + "|AB Only 3 RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		BAonly_AADT_vec_3 = GetDataVector(link_layer_info[11] + "|BA Only 3 RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 3
		Both_Flow_vecAB_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		Both_Flow_vecBA_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[BA_Flow2010]",)
		ABonly_Flow_vec_3 = GetDataVector(link_layer_info[11] + "|AB Only 3 RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		BAonly_Flow_vec_3 = GetDataVector(link_layer_info[11] + "|BA Only 3 RMSPE Set", "[VT Region Links].[BA_Flow2010]",)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 30
		Both_AADT_vecAB_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		Both_AADT_vecBA_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 30
		Both_Flow_vecAB_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		Both_Flow_vecBA_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[BA_Flow2010]",)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 40
		Both_AADT_vecAB_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		Both_AADT_vecBA_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 40
		Both_Flow_vecAB_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		Both_Flow_vecBA_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[BA_Flow2010]",)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 50+
		Both_AADT_vecAB_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[2010_AB_AADT]",)
		Both_AADT_vecBA_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[2010_BA_AADT]",)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 50+
		Both_Flow_vecAB_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[AB_Flow2010]",)
		Both_Flow_vecBA_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[BA_Flow2010]",)

		//Calculate the squared errors (the first part of the RMSPE calculation) for the Full set
		Both_SE_vecAB = pow((Both_AADT_vecAB - Both_Flow_vecAB), 2)
		Both_SE_vecBA = pow((Both_AADT_vecBA - Both_Flow_vecBA), 2)
		ABonly_SE_vec = pow((ABonly_AADT_vec - ABonly_Flow_vec), 2)
		BAonly_SE_vec = pow((BAonly_AADT_vec - BAonly_Flow_vec), 2)

		Both_SE_arrAB = V2A(Both_SE_vecAB)
		Both_SE_arrBA = V2A(Both_SE_vecBA)
		ABonly_SE_arr = V2A(ABonly_SE_vec)
		BAonly_SE_arr = V2A(BAonly_SE_vec)

		Both_ID_vec = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[ID]",)
		ABonly_ID_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[ID]",)
		BAonly_ID_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[ID]",)

		Both_ID_arr = V2A(Both_ID_vec)
		ABonly_ID_arr = V2A(ABonly_ID_vec)
		BAonly_ID_arr = V2A(BAonly_ID_vec)

		//Calculate the squared errors (the first part of the RMSPE calculation) for the IE set
		//Both_SE_vecAB_IE = pow((Both_AADT_vecAB_IE - Both_Flow_vecAB_IE), 2)
		//Both_SE_vecBA_IE = pow((Both_AADT_vecBA_IE - Both_Flow_vecBA_IE), 2)
		//ABonly_SE_vec_IE = pow((ABonly_AADT_vec_IE - ABonly_Flow_vec_IE), 2)
		//BAonly_SE_vec_IE = pow((BAonly_AADT_vec_IE - BAonly_Flow_vec_IE), 2)

		//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 1
		Both_SE_vecAB_1 = pow((Both_AADT_vecAB_1 - Both_Flow_vecAB_1), 2)
		Both_SE_vecBA_1 = pow((Both_AADT_vecBA_1 - Both_Flow_vecBA_1), 2)
		ABonly_SE_vec_1 = pow((ABonly_AADT_vec_1 - ABonly_Flow_vec_1), 2)
		BAonly_SE_vec_1 = pow((BAonly_AADT_vec_1 - BAonly_Flow_vec_1), 2)

		//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 2
		Both_SE_vecAB_2 = pow((Both_AADT_vecAB_2 - Both_Flow_vecAB_2), 2)
		Both_SE_vecBA_2 = pow((Both_AADT_vecBA_2 - Both_Flow_vecBA_2), 2)
		ABonly_SE_vec_2 = pow((ABonly_AADT_vec_2 - ABonly_Flow_vec_2), 2)
		BAonly_SE_vec_2 = pow((BAonly_AADT_vec_2 - BAonly_Flow_vec_2), 2)

		//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 3
		Both_SE_vecAB_3 = pow((Both_AADT_vecAB_3 - Both_Flow_vecAB_3), 2)
		Both_SE_vecBA_3 = pow((Both_AADT_vecBA_3 - Both_Flow_vecBA_3), 2)
		ABonly_SE_vec_3 = pow((ABonly_AADT_vec_3 - ABonly_Flow_vec_3), 2)
		BAonly_SE_vec_3 = pow((BAonly_AADT_vec_3 - BAonly_Flow_vec_3), 2)

		//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 30
		Both_SE_vecAB_30 = pow((Both_AADT_vecAB_30 - Both_Flow_vecAB_30), 2)
		Both_SE_vecBA_30 = pow((Both_AADT_vecBA_30 - Both_Flow_vecBA_30), 2)

		//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 40
		Both_SE_vecAB_40 = pow((Both_AADT_vecAB_40 - Both_Flow_vecAB_40), 2)
		Both_SE_vecBA_40 = pow((Both_AADT_vecBA_40 - Both_Flow_vecBA_40), 2)

		//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 50
		Both_SE_vecAB_50 = pow((Both_AADT_vecAB_50 - Both_Flow_vecAB_50), 2)
		Both_SE_vecBA_50 = pow((Both_AADT_vecBA_50 - Both_Flow_vecBA_50), 2)

		//Create and populate an output table with the Full set of SEs
		SE_out = CreateTable("SE Output", out_path + "\\SE_Out.bin", "FFB", {{"ID", "Integer",8, null,"No"}, {"AB SE", "Real", 16, 0, "No"}, {"BA SE", "Real", 16, 0, "No"}})

		for i = 1 to n_both do

			last_rh = AddRecords(SE_out, {"ID", "AB SE", "BA SE"}, {{Both_ID_arr[i], Both_SE_arrAB[i], Both_SE_arrBA[i]}}, )

            end

		for j = 1 to n_AB_only do

			last_rh = AddRecords(SE_out, {"ID", "AB SE"}, {{ABonly_ID_arr[j], ABonly_SE_arr[j]}}, )

            end

		for k = 1 to n_BA_only do

			last_rh = AddRecords(SE_out, {"ID", "BA SE"}, {{BAonly_ID_arr[k], BAonly_SE_arr[k]}}, )

            end

		//Do the final RMSPE calculation for the Full set
		Both_SE_vecABsum = VectorStatistic(Both_SE_vecAB, "Sum", {"True",, })
		Both_SE_vecBAsum = VectorStatistic(Both_SE_vecBA, "Sum", {"True",, }) 
		ABonly_SE_vecsum = VectorStatistic(ABonly_SE_vec, "Sum", {"True",, })
		BAonly_SE_vecsum = VectorStatistic(BAonly_SE_vec, "Sum", {"True",, })
		Both_Flow_vecABsum = VectorStatistic(Both_Flow_vecAB, "Sum", {"True",, })
		Both_Flow_vecBAsum = VectorStatistic(Both_Flow_vecBA, "Sum", {"True",, })
		ABonly_Flow_vecsum = VectorStatistic(ABonly_Flow_vec, "Sum", {"True",, })
		BAonly_Flow_vecsum = VectorStatistic(BAonly_Flow_vec, "Sum", {"True",, })
		Both_AADT_vecABsum = VectorStatistic(Both_AADT_vecAB, "Sum", {"True",, })
		Both_AADT_vecBAsum = VectorStatistic(Both_AADT_vecBA, "Sum", {"True",, })
		ABonly_AADT_vecsum = VectorStatistic(ABonly_AADT_vec, "Sum", {"True",, })
		BAonly_AADT_vecsum = VectorStatistic(BAonly_AADT_vec, "Sum", {"True",, })

		Total_SE = ABonly_SE_vecsum + BAonly_SE_vecsum + Both_SE_vecABsum + Both_SE_vecBAsum
		Total_Flow = Both_Flow_vecABsum + Both_Flow_vecBAsum + ABonly_Flow_vecsum + BAonly_Flow_vecsum
		Total_Count = n_both + n_AB_only + n_BA_only
		Total_AADT = Both_AADT_vecABsum + Both_AADT_vecBAsum + ABonly_AADT_vecsum + BAonly_AADT_vecsum

		RMSPE_full = (pow((Total_SE)/(Total_Count),.5))/((Total_Flow)/(Total_Count))

		//Do the final RMSPE calculation for the IE set
		// Both_SE_vecABsum_IE = VectorStatistic(Both_SE_vecAB_IE, "Sum", {"True",, })
		// Both_SE_vecBAsum_IE = VectorStatistic(Both_SE_vecBA_IE, "Sum", {"True",, }) 
		// ABonly_SE_vecsum_IE = VectorStatistic(ABonly_SE_vec_IE, "Sum", {"True",, })
		// BAonly_SE_vecsum_IE = VectorStatistic(BAonly_SE_vec_IE, "Sum", {"True",, })
		// Both_Flow_vecABsum_IE = VectorStatistic(Both_Flow_vecAB_IE, "Sum", {"True",, })
		// Both_Flow_vecBAsum_IE = VectorStatistic(Both_Flow_vecBA_IE, "Sum", {"True",, })
		// ABonly_Flow_vecsum_IE = VectorStatistic(ABonly_Flow_vec_IE, "Sum", {"True",, })
		// BAonly_Flow_vecsum_IE = VectorStatistic(BAonly_Flow_vec_IE, "Sum", {"True",, })
		// Both_AADT_vecABsum_IE = VectorStatistic(Both_AADT_vecAB_IE, "Sum", {"True",, })
		// Both_AADT_vecBAsum_IE = VectorStatistic(Both_AADT_vecBA_IE, "Sum", {"True",, })
		// ABonly_AADT_vecsum_IE = VectorStatistic(ABonly_AADT_vec_IE, "Sum", {"True",, })
		// BAonly_AADT_vecsum_IE = VectorStatistic(BAonly_AADT_vec_IE, "Sum", {"True",, })

		// Total_SE_IE = ABonly_SE_vecsum_IE + BAonly_SE_vecsum_IE + Both_SE_vecABsum_IE + Both_SE_vecBAsum_IE
		// Total_Flow_IE = Both_Flow_vecABsum_IE + Both_Flow_vecBAsum_IE + ABonly_Flow_vecsum_IE + BAonly_Flow_vecsum_IE
		// Total_Count_IE = n_both_ie + n_AB_only_ie + n_BA_only_ie
		// Total_AADT_IE = Both_AADT_vecABsum_IE + Both_AADT_vecBAsum_IE + ABonly_AADT_vecsum_IE + BAonly_AADT_vecsum_IE

		// RMSPE_IE = (pow((Total_SE_IE)/(Total_Count_IE),.5))/((Total_Flow_IE)/(Total_Count_IE))

		//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 1
		Both_SE_vecABsum_1 = VectorStatistic(Both_SE_vecAB_1, "Sum", {"True",, })
		Both_SE_vecBAsum_1 = VectorStatistic(Both_SE_vecBA_1, "Sum", {"True",, }) 
		ABonly_SE_vecsum_1 = VectorStatistic(ABonly_SE_vec_1, "Sum", {"True",, })
		BAonly_SE_vecsum_1 = VectorStatistic(BAonly_SE_vec_1, "Sum", {"True",, })
		Both_Flow_vecABsum_1 = VectorStatistic(Both_Flow_vecAB_1, "Sum", {"True",, })
		Both_Flow_vecBAsum_1 = VectorStatistic(Both_Flow_vecBA_1, "Sum", {"True",, })
		ABonly_Flow_vecsum_1 = VectorStatistic(ABonly_Flow_vec_1, "Sum", {"True",, })
		BAonly_Flow_vecsum_1 = VectorStatistic(BAonly_Flow_vec_1, "Sum", {"True",, })
		Both_AADT_vecABsum_1 = VectorStatistic(Both_AADT_vecAB_1, "Sum", {"True",, })
		Both_AADT_vecBAsum_1 = VectorStatistic(Both_AADT_vecBA_1, "Sum", {"True",, })
		ABonly_AADT_vecsum_1 = VectorStatistic(ABonly_AADT_vec_1, "Sum", {"True",, })
		BAonly_AADT_vecsum_1 = VectorStatistic(BAonly_AADT_vec_1, "Sum", {"True",, })

		Total_SE_1 = ABonly_SE_vecsum_1 + BAonly_SE_vecsum_1 + Both_SE_vecABsum_1 + Both_SE_vecBAsum_1
		Total_Flow_1 = Both_Flow_vecABsum_1 + Both_Flow_vecBAsum_1 + ABonly_Flow_vecsum_1 + BAonly_Flow_vecsum_1
		Total_Count_1 = n_both_1 + n_AB_only_1 + n_BA_only_1
		Total_AADT_1 = Both_AADT_vecABsum_1 + Both_AADT_vecBAsum_1 + ABonly_AADT_vecsum_1 + BAonly_AADT_vecsum_1

		RMSPE_1 = (pow((Total_SE_1)/(Total_Count_1),.5))/((Total_Flow_1)/(Total_Count_1))

		//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 2
		Both_SE_vecABsum_2 = VectorStatistic(Both_SE_vecAB_2, "Sum", {"True",, })
		Both_SE_vecBAsum_2 = VectorStatistic(Both_SE_vecBA_2, "Sum", {"True",, }) 
		ABonly_SE_vecsum_2 = VectorStatistic(ABonly_SE_vec_2, "Sum", {"True",, })
		BAonly_SE_vecsum_2 = VectorStatistic(BAonly_SE_vec_2, "Sum", {"True",, })
		Both_Flow_vecABsum_2 = VectorStatistic(Both_Flow_vecAB_2, "Sum", {"True",, })
		Both_Flow_vecBAsum_2 = VectorStatistic(Both_Flow_vecBA_2, "Sum", {"True",, })
		ABonly_Flow_vecsum_2 = VectorStatistic(ABonly_Flow_vec_2, "Sum", {"True",, })
		BAonly_Flow_vecsum_2 = VectorStatistic(BAonly_Flow_vec_2, "Sum", {"True",, })
		Both_AADT_vecABsum_2 = VectorStatistic(Both_AADT_vecAB_2, "Sum", {"True",, })
		Both_AADT_vecBAsum_2 = VectorStatistic(Both_AADT_vecBA_2, "Sum", {"True",, })
		ABonly_AADT_vecsum_2 = VectorStatistic(ABonly_AADT_vec_2, "Sum", {"True",, })
		BAonly_AADT_vecsum_2 = VectorStatistic(BAonly_AADT_vec_2, "Sum", {"True",, })

		Total_AADT_2 = Both_AADT_vecABsum_2 + Both_AADT_vecBAsum_2 + ABonly_AADT_vecsum_2 + BAonly_AADT_vecsum_2

		Total_SE_2 = ABonly_SE_vecsum_2 + BAonly_SE_vecsum_2 + Both_SE_vecABsum_2 + Both_SE_vecBAsum_2
		Total_Flow_2 = Both_Flow_vecABsum_2 + Both_Flow_vecBAsum_2 + ABonly_Flow_vecsum_2 + BAonly_Flow_vecsum_2
		Total_Count_2 = n_both_2 + n_AB_only_2 + n_BA_only_2

		RMSPE_2 = (pow((Total_SE_2)/(Total_Count_2),.5))/((Total_Flow_2)/(Total_Count_2))

		//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 3
		Both_SE_vecABsum_3 = VectorStatistic(Both_SE_vecAB_3, "Sum", {"True",, })
		Both_SE_vecBAsum_3 = VectorStatistic(Both_SE_vecBA_3, "Sum", {"True",, }) 
		ABonly_SE_vecsum_3 = VectorStatistic(ABonly_SE_vec_3, "Sum", {"True",, })
		BAonly_SE_vecsum_3 = VectorStatistic(BAonly_SE_vec_3, "Sum", {"True",, })
		Both_Flow_vecABsum_3 = VectorStatistic(Both_Flow_vecAB_3, "Sum", {"True",, })
		Both_Flow_vecBAsum_3 = VectorStatistic(Both_Flow_vecBA_3, "Sum", {"True",, })
		ABonly_Flow_vecsum_3 = VectorStatistic(ABonly_Flow_vec_3, "Sum", {"True",, })
		BAonly_Flow_vecsum_3 = VectorStatistic(BAonly_Flow_vec_3, "Sum", {"True",, })
		Both_AADT_vecABsum_3 = VectorStatistic(Both_AADT_vecAB_3, "Sum", {"True",, })
		Both_AADT_vecBAsum_3 = VectorStatistic(Both_AADT_vecBA_3, "Sum", {"True",, })
		ABonly_AADT_vecsum_3 = VectorStatistic(ABonly_AADT_vec_3, "Sum", {"True",, })
		BAonly_AADT_vecsum_3 = VectorStatistic(BAonly_AADT_vec_3, "Sum", {"True",, })

		Total_AADT_3 = Both_AADT_vecABsum_3 + Both_AADT_vecBAsum_3 + ABonly_AADT_vecsum_3 + BAonly_AADT_vecsum_3

		Total_SE_3 = ABonly_SE_vecsum_3 + BAonly_SE_vecsum_3 + Both_SE_vecABsum_3 + Both_SE_vecBAsum_3
		Total_Flow_3 = Both_Flow_vecABsum_3 + Both_Flow_vecBAsum_3 + ABonly_Flow_vecsum_3 + BAonly_Flow_vecsum_3
		Total_Count_3 = n_both_3 + n_AB_only_3 + n_BA_only_3

		RMSPE_3 = (pow((Total_SE_3)/(Total_Count_3),.5))/((Total_Flow_3)/(Total_Count_3))

		//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 30
		Both_SE_vecABsum_30 = VectorStatistic(Both_SE_vecAB_30, "Sum", {"True",, })
		Both_SE_vecBAsum_30 = VectorStatistic(Both_SE_vecBA_30, "Sum", {"True",, }) 
		Both_Flow_vecABsum_30 = VectorStatistic(Both_Flow_vecAB_30, "Sum", {"True",, })
		Both_Flow_vecBAsum_30 = VectorStatistic(Both_Flow_vecBA_30, "Sum", {"True",, })
		Both_AADT_vecABsum_30 = VectorStatistic(Both_AADT_vecAB_30, "Sum", {"True",, })
		Both_AADT_vecBAsum_30 = VectorStatistic(Both_AADT_vecBA_30, "Sum", {"True",, })

		Total_AADT_30 = Both_AADT_vecABsum_30 + Both_AADT_vecBAsum_30
		
		Total_SE_30 = Both_SE_vecABsum_30 + Both_SE_vecBAsum_30
		Total_Flow_30 = Both_Flow_vecABsum_30 + Both_Flow_vecBAsum_30
		Total_Count_30 = n_both_30

		RMSPE_30 = (pow((Total_SE_30)/(Total_Count_30),.5))/((Total_Flow_30)/(Total_Count_30))

		//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 40
		Both_SE_vecABsum_40 = VectorStatistic(Both_SE_vecAB_40, "Sum", {"True",, })
		Both_SE_vecBAsum_40 = VectorStatistic(Both_SE_vecBA_40, "Sum", {"True",, }) 
		Both_Flow_vecABsum_40 = VectorStatistic(Both_Flow_vecAB_40, "Sum", {"True",, })
		Both_Flow_vecBAsum_40 = VectorStatistic(Both_Flow_vecBA_40, "Sum", {"True",, })
		Both_AADT_vecABsum_40 = VectorStatistic(Both_AADT_vecAB_40, "Sum", {"True",, })
		Both_AADT_vecBAsum_40 = VectorStatistic(Both_AADT_vecBA_40, "Sum", {"True",, })

		Total_AADT_40 = Both_AADT_vecABsum_40 + Both_AADT_vecBAsum_40

		Total_SE_40 = Both_SE_vecABsum_40 + Both_SE_vecBAsum_40
		Total_Flow_40 = Both_Flow_vecABsum_40 + Both_Flow_vecBAsum_40
		Total_Count_40 = n_both_40

		RMSPE_40 = (pow((Total_SE_40)/(Total_Count_40),.5))/((Total_Flow_40)/(Total_Count_40))

		//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 50+
		Both_SE_vecABsum_50 = VectorStatistic(Both_SE_vecAB_50, "Sum", {"True",, })
		Both_SE_vecBAsum_50 = VectorStatistic(Both_SE_vecBA_50, "Sum", {"True",, }) 
		Both_Flow_vecABsum_50 = VectorStatistic(Both_Flow_vecAB_50, "Sum", {"True",, })
		Both_Flow_vecBAsum_50 = VectorStatistic(Both_Flow_vecBA_50, "Sum", {"True",, })
		Both_AADT_vecABsum_50 = VectorStatistic(Both_AADT_vecAB_50, "Sum", {"True",, })
		Both_AADT_vecBAsum_50 = VectorStatistic(Both_AADT_vecBA_50, "Sum", {"True",, })

		Total_AADT_50 = Both_AADT_vecABsum_50 + Both_AADT_vecBAsum_50

		Total_SE_50 = Both_SE_vecABsum_50 + Both_SE_vecBAsum_50
		Total_Flow_50 = Both_Flow_vecABsum_50 + Both_Flow_vecBAsum_50
		Total_Count_50 = n_both_50

		RMSPE_50 = (pow((Total_SE_50)/(Total_Count_50),.5))/((Total_Flow_50)/(Total_Count_50))

		RMSPE_out = CreateTable("RMSPE Outputs", out_path + "\\RMSPE_Outputs.bin", "FFB", {{"Set", "String", 20, null, "No"}, {"Count", "Integer", 8, null, "No"}, {"Sum of SEs", "Real", 16, 0, "No"}, {"Sum of Flows", "Real", 16, 0, "No"}, {"Sum of AADTs", "Real", 16, 0, "No"}, {"RMSPE", "Real", 8, 3, "No"}})

		full_rh = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Full", Total_Count, Total_SE, Total_Flow, Total_AADT, RMSPE_full}}, )
		ie_rh = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Int_Ext", Total_Count_IE, Total_SE_IE, Total_Flow_IE, Total_AADT_IE, RMSPE_IE}}, )
		rh_1 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 1", Total_Count_1, Total_SE_1, Total_Flow_1, Total_AADT_1, RMSPE_1}}, )
		rh_2 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 2", Total_Count_2, Total_SE_2, Total_Flow_2, Total_AADT_2, RMSPE_2}}, )
		rh_3 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 3", Total_Count_3, Total_SE_3, Total_Flow_3, Total_AADT_3, RMSPE_3}}, )
		rh_30 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 30", Total_Count_30, Total_SE_30, Total_Flow_30, Total_AADT_30, RMSPE_30}}, )
		rh_40 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 40", Total_Count_40, Total_SE_40, Total_Flow_40, Total_AADT_40, RMSPE_40}}, )
		rh_50 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 50+", Total_Count_50, Total_SE_50, Total_Flow_50, Total_AADT_50, RMSPE_50}}, )

		//Close everything and void Options
        maps = GetMapNames()
        for i = 1 to maps.length do
            CloseMap(maps[i])
            end

        vws = GetViewNames()
        for i = 1 to vws.length do
            CloseView(vws[i])
            end
            
        Opts = null
        
        end
		
	//Forecast-year assignment, including 2015 assignment	
	else do
	
		by = 2010
		fy = by + period
		
		if period = 5 then do 
			fy_outpath = out_path + "\\" + "Update_Year_2015"
			end
		else if period = 9 then do
			fy_outpath = out_path + "\\" + "Update_Year_2019"
			end
		else do
			fy_outpath = out_path + "\\" + "Forecast_Year_" + R2S(fy)
			end
		
		//Activate a new network with the links that will have been constructed by fy
		if fy < 2020 then do
			SetMapNetworkFileName(om7, input_dir + "2015modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2015modelnet.net")
			fynet = input_dir + "2015modelnet.net"
			end
		if fy >= 2020 and fy < 2025 then do
			SetMapNetworkFileName(om7, input_dir + "2020modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2020modelnet.net")
			fynet = input_dir + "2020modelnet.net"
			end
		if fy >= 2025 and fy < 2035 then do
			SetMapNetworkFileName(om7, input_dir + "2025modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2025modelnet.net")
			fynet = input_dir + "2025modelnet.net"
			end
		if fy >= 2035 and fy < 2045 then do
			SetMapNetworkFileName(om7, input_dir + "2035modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2035modelnet.net")
			fynet = input_dir + "2035modelnet.net"
			end
		if fy >= 2045 then do
			SetMapNetworkFileName(om7, input_dir + "2045modelnet.net")
			fynet_handle = ReadNetwork(input_dir + "2045modelnet.net")
			fynet = input_dir + "2045modelnet.net"
			end

		//Get a handle on the Gravity output matrix and create the currency to use for the assignment macro
		gravity_out = OpenMatrix(fy_outpath + "\\Gravity_RawFY.mtx", )
		nodeid_mc_array = CreateMatrixCurrencies(gravity_out, "Row ID's", "Col ID's", )

		//Get specs on the link layer for the assignment macro
		link_layer_info = GetLayerInfo("VT Region Links")
		link_path = SplitPath(link_layer_info[10])
		
		//Run the MMA assignment
		Opts = null
		Opts.Input.Database = link_layer_info[10]
		Opts.Input.Network = fynet
		Opts.Input.[OD Matrix Currency] = nodeid_mc_array.[HBW_SD]
		Opts.Input.[Exclusion Link Sets] = {{link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Trucks", "Select * where NoTrucks = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}}
		Opts.Field.[Turn Attributes] = {, }
		Opts.Field.[Class Names] = {"TRUCK_VTs", "PassCar_VTs"}
		Opts.Field.[Operating Cost Fields] = {"None", "None"}
		Opts.Field.[PCE Fields] = {"None", "None"}
		Opts.Field.[VDF Fld Names] = {"FF_Time", "Daily_Cap", "Alpha", "Beta", "None"}
		Opts.Global.[Load Method] = "UE"
		Opts.Global.[Loading Multiplier] = 1
		Opts.Global.[N Conjugate] = 2
		Opts.Global.Convergence = conv
		Opts.Global.Iterations = 500
		Opts.Global.[Number of Classes] = 2
		Opts.Global.[Class PCEs] = {1, 1}
		Opts.Global.[Class VOIs] = {1, 1}
		Opts.Global.[VDF DLL] = "bpr.vdf"
		Opts.Global.[VDF Defaults] = {, , 0.15, 4, 0}
		Opts.Output.[Flow Table] = fy_outpath + "\\MMA_LinkFlowFY.bin"
		Opts.Output.[Iteration Log] = fy_outpath + "\\MMA_IterationLogFY.bin"

		ret_value_mma_fy = RunMacro("TCB Run Procedure", "MMA", Opts, &Ret)
		
		if period = 5 then do
			
			//Open Link Flow Table and join it to the link layer table
			FlowViewFY  = OpenTable("FlowViewFY", "FFB", {fy_outpath + "\\MMA_LinkFlowFY.bin"}, )
			FinalViewFY = JoinViews("FinalViewFY", link_layer_info[11] + "." + "ID", FlowViewFY + "." + "ID1",)
			
			SelectFromNetwork("FY Links", "Several", fynet_handle, {{"Include", "All"}})

			//Fill the 2015 flow fields into the link layer
			Opts = null
			Opts.Input.[Dataview Set] = {{link_layer_info[10] + "|" + link_layer_info[11], "FlowViewFY", {"ID"}, {"ID1"}}, "FinalViewFY"}
			Opts.Global.Fields = {link_layer_info[11] + ".Tot_Flow2015", link_layer_info[11] + ".AB_Flow2015", link_layer_info[11] + ".BA_Flow2015"}
			Opts.Global.Method = "Formula"
			Opts.Global.Parameter = {"[FlowViewFY].Tot_Flow", "[FlowViewFY].AB_Flow", "[FlowViewFY].BA_Flow"}
			ret_value_filldat5 = RunMacro("TCB Run Operation", "Fill Dataview", Opts, &Ret)
		
			//Calculate the RMSPE for the 2015 run

			//Create RMSPE Selection Sets, limited to those links that have a traffic count, and whose flow is greater than flowmin
			flowmin = 500
			flowmin_str = R2S(flowmin)

			//Selection sets for the Full set of links
			qryboth_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("Both RMSPE Set", "Several", qryboth_RMSPE)
			qryABonly_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2015 > " + flowmin_str
			SelectByQuery("AB Only RMSPE Set", "Several", qryABonly_RMSPE)
			qryBAonly_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and [2015_AB_AADT] = null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("BA Only RMSPE Set", "Several", qryBAonly_RMSPE)

			//Selection sets for the internal-external links
			qryboth_RMSPE_IE = "Select * where [Int_Ext Link] = 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("Both IE RMSPE Set", "Several", qryboth_RMSPE_IE)
			qryABonly_RMSPE_IE = "Select * where [Int_Ext Link] = 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2015 > " + flowmin_str
			SelectByQuery("AB Only IE RMSPE Set", "Several", qryABonly_RMSPE_IE)
			qryBAonly_RMSPE_IE = "Select * where [Int_Ext Link] = 1 and ValidforRMSPE = 1 and [2015_AB_AADT] = null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("BA Only IE RMSPE Set", "Several", qryBAonly_RMSPE_IE)

			//Selection sets for AOT Functional Class 1
			qryboth_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("Both 1 RMSPE Set", "Several", qryboth_RMSPE_1)
			qryABonly_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2015 > " + flowmin_str
			SelectByQuery("AB Only 1 RMSPE Set", "Several", qryABonly_RMSPE_1)
			qryBAonly_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] = null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("BA Only 1 RMSPE Set", "Several", qryBAonly_RMSPE_1)

			//Selection sets for AOT Functional Class 2
			qryboth_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("Both 2 RMSPE Set", "Several", qryboth_RMSPE_2)
			qryABonly_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2015 > " + flowmin_str
			SelectByQuery("AB Only 2 RMSPE Set", "Several", qryABonly_RMSPE_2)
			qryBAonly_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] = null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("BA Only 2 RMSPE Set", "Several", qryBAonly_RMSPE_2)

			//Selection sets for AOT Functional Class 3
			qryboth_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("Both 3 RMSPE Set", "Several", qryboth_RMSPE_3)
			qryABonly_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2015 > " + flowmin_str
			SelectByQuery("AB Only 3 RMSPE Set", "Several", qryABonly_RMSPE_3)
			qryBAonly_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] = null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("BA Only 3 RMSPE Set", "Several", qryBAonly_RMSPE_3)

			//Selection sets for AOT Functional Class 30
			qryboth_RMSPE_30 = "Select * where [AOT_Func_Class] > 29 and [AOT_Func_Class] < 40 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("Both 30 RMSPE Set", "Several", qryboth_RMSPE_30)

			//Selection sets for AOT Functional Class 40
			qryboth_RMSPE_40 = "Select * where [AOT_Func_Class] > 39 and [AOT_Func_Class] < 50 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("Both 40 RMSPE Set", "Several", qryboth_RMSPE_40)

			//Selection sets for AOT Functional Class 50+
			qryboth_RMSPE_50 = "Select * where [AOT_Func_Class] > 49 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2015_AB_AADT] <> null and [2015_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2015 > " + flowmin_str
			SelectByQuery("Both 50 RMSPE Set", "Several", qryboth_RMSPE_50)

			n_both = GetSetCount("Both RMSPE Set")
			n_AB_only = GetSetCount("AB Only RMSPE Set")
			n_BA_only = GetSetCount("BA Only RMSPE Set")

			// n_both_ie = GetSetCount("Both IE RMSPE Set")
			// n_AB_only_ie = GetSetCount("AB Only IE RMSPE Set")
			// n_BA_only_ie = GetSetCount("BA Only IE RMSPE Set")

			n_both_1 = GetSetCount("Both 1 RMSPE Set")
			n_AB_only_1 = GetSetCount("AB Only 1 RMSPE Set")
			n_BA_only_1 = GetSetCount("BA Only 1 RMSPE Set")
			n_both_2 = GetSetCount("Both 2 RMSPE Set")
			n_AB_only_2 = GetSetCount("AB Only 2 RMSPE Set")
			n_BA_only_2 = GetSetCount("BA Only 2 RMSPE Set")
			n_both_3 = GetSetCount("Both 3 RMSPE Set")
			n_AB_only_3 = GetSetCount("AB Only 3 RMSPE Set")
			n_BA_only_3 = GetSetCount("BA Only 3 RMSPE Set")
			n_both_30 = GetSetCount("Both 30 RMSPE Set")
			n_both_40 = GetSetCount("Both 40 RMSPE Set")
			n_both_50 = GetSetCount("Both 50 RMSPE Set")

			//Get vectors for AADT fields for the Full set
			Both_AADT_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			Both_AADT_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)
			ABonly_AADT_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			BAonly_AADT_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)

			//Get vectors for flow fields for the Full set
			Both_Flow_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			Both_Flow_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[BA_Flow2015]",)
			ABonly_Flow_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			BAonly_Flow_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links].[BA_Flow2015]",)

			//Get vectors for AADT fields for IE links
			// Both_AADT_vecAB_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			// Both_AADT_vecBA_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)
			// ABonly_AADT_vec_IE = GetDataVector(link_layer_info[11] + "|AB Only IE RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			// BAonly_AADT_vec_IE = GetDataVector(link_layer_info[11] + "|BA Only IE RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)

			//Get vectors for flow fields for IE links
			// Both_Flow_vecAB_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			// Both_Flow_vecBA_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[BA_Flow2015]",)
			// ABonly_Flow_vec_IE = GetDataVector(link_layer_info[11] + "|AB Only IE RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			// BAonly_Flow_vec_IE = GetDataVector(link_layer_info[11] + "|BA Only IE RMSPE Set", "[VT Region Links].[BA_Flow2015]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 1
			Both_AADT_vecAB_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			Both_AADT_vecBA_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)
			ABonly_AADT_vec_1 = GetDataVector(link_layer_info[11] + "|AB Only 1 RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			BAonly_AADT_vec_1 = GetDataVector(link_layer_info[11] + "|BA Only 1 RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functiona Class = 1
			Both_Flow_vecAB_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			Both_Flow_vecBA_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[BA_Flow2015]",)
			ABonly_Flow_vec_1 = GetDataVector(link_layer_info[11] + "|AB Only 1 RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			BAonly_Flow_vec_1 = GetDataVector(link_layer_info[11] + "|BA Only 1 RMSPE Set", "[VT Region Links].[BA_Flow2015]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 2
			Both_AADT_vecAB_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			Both_AADT_vecBA_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)
			ABonly_AADT_vec_2 = GetDataVector(link_layer_info[11] + "|AB Only 2 RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			BAonly_AADT_vec_2 = GetDataVector(link_layer_info[11] + "|BA Only 2 RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 2
			Both_Flow_vecAB_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			Both_Flow_vecBA_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[BA_Flow2015]",)
			ABonly_Flow_vec_2 = GetDataVector(link_layer_info[11] + "|AB Only 2 RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			BAonly_Flow_vec_2 = GetDataVector(link_layer_info[11] + "|BA Only 2 RMSPE Set", "[VT Region Links].[BA_Flow2015]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 3
			Both_AADT_vecAB_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			Both_AADT_vecBA_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)
			ABonly_AADT_vec_3 = GetDataVector(link_layer_info[11] + "|AB Only 3 RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			BAonly_AADT_vec_3 = GetDataVector(link_layer_info[11] + "|BA Only 3 RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 3
			Both_Flow_vecAB_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			Both_Flow_vecBA_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[BA_Flow2015]",)
			ABonly_Flow_vec_3 = GetDataVector(link_layer_info[11] + "|AB Only 3 RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			BAonly_Flow_vec_3 = GetDataVector(link_layer_info[11] + "|BA Only 3 RMSPE Set", "[VT Region Links].[BA_Flow2015]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 30
			Both_AADT_vecAB_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			Both_AADT_vecBA_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 30
			Both_Flow_vecAB_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			Both_Flow_vecBA_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[BA_Flow2015]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 40
			Both_AADT_vecAB_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			Both_AADT_vecBA_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 40
			Both_Flow_vecAB_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			Both_Flow_vecBA_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[BA_Flow2015]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 50+
			Both_AADT_vecAB_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[2015_AB_AADT]",)
			Both_AADT_vecBA_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[2015_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 50+
			Both_Flow_vecAB_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[AB_Flow2015]",)
			Both_Flow_vecBA_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[BA_Flow2015]",)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the Full set
			Both_SE_vecAB = pow((Both_AADT_vecAB - Both_Flow_vecAB), 2)
			Both_SE_vecBA = pow((Both_AADT_vecBA - Both_Flow_vecBA), 2)
			ABonly_SE_vec = pow((ABonly_AADT_vec - ABonly_Flow_vec), 2)
			BAonly_SE_vec = pow((BAonly_AADT_vec - BAonly_Flow_vec), 2)

			Both_SE_arrAB = V2A(Both_SE_vecAB)
			Both_SE_arrBA = V2A(Both_SE_vecBA)
			ABonly_SE_arr = V2A(ABonly_SE_vec)
			BAonly_SE_arr = V2A(BAonly_SE_vec)

			Both_ID_vec = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[ID]",)
			ABonly_ID_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[ID]",)
			BAonly_ID_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[ID]",)

			Both_ID_arr = V2A(Both_ID_vec)
			ABonly_ID_arr = V2A(ABonly_ID_vec)
			BAonly_ID_arr = V2A(BAonly_ID_vec)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the IE set
			// Both_SE_vecAB_IE = pow((Both_AADT_vecAB_IE - Both_Flow_vecAB_IE), 2)
			// Both_SE_vecBA_IE = pow((Both_AADT_vecBA_IE - Both_Flow_vecBA_IE), 2)
			// ABonly_SE_vec_IE = pow((ABonly_AADT_vec_IE - ABonly_Flow_vec_IE), 2)
			// BAonly_SE_vec_IE = pow((BAonly_AADT_vec_IE - BAonly_Flow_vec_IE), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 1
			Both_SE_vecAB_1 = pow((Both_AADT_vecAB_1 - Both_Flow_vecAB_1), 2)
			Both_SE_vecBA_1 = pow((Both_AADT_vecBA_1 - Both_Flow_vecBA_1), 2)
			ABonly_SE_vec_1 = pow((ABonly_AADT_vec_1 - ABonly_Flow_vec_1), 2)
			BAonly_SE_vec_1 = pow((BAonly_AADT_vec_1 - BAonly_Flow_vec_1), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 2
			Both_SE_vecAB_2 = pow((Both_AADT_vecAB_2 - Both_Flow_vecAB_2), 2)
			Both_SE_vecBA_2 = pow((Both_AADT_vecBA_2 - Both_Flow_vecBA_2), 2)
			ABonly_SE_vec_2 = pow((ABonly_AADT_vec_2 - ABonly_Flow_vec_2), 2)
			BAonly_SE_vec_2 = pow((BAonly_AADT_vec_2 - BAonly_Flow_vec_2), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 3
			Both_SE_vecAB_3 = pow((Both_AADT_vecAB_3 - Both_Flow_vecAB_3), 2)
			Both_SE_vecBA_3 = pow((Both_AADT_vecBA_3 - Both_Flow_vecBA_3), 2)
			ABonly_SE_vec_3 = pow((ABonly_AADT_vec_3 - ABonly_Flow_vec_3), 2)
			BAonly_SE_vec_3 = pow((BAonly_AADT_vec_3 - BAonly_Flow_vec_3), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 30
			Both_SE_vecAB_30 = pow((Both_AADT_vecAB_30 - Both_Flow_vecAB_30), 2)
			Both_SE_vecBA_30 = pow((Both_AADT_vecBA_30 - Both_Flow_vecBA_30), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 40
			Both_SE_vecAB_40 = pow((Both_AADT_vecAB_40 - Both_Flow_vecAB_40), 2)
			Both_SE_vecBA_40 = pow((Both_AADT_vecBA_40 - Both_Flow_vecBA_40), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 50+
			Both_SE_vecAB_50 = pow((Both_AADT_vecAB_50 - Both_Flow_vecAB_50), 2)
			Both_SE_vecBA_50 = pow((Both_AADT_vecBA_50 - Both_Flow_vecBA_50), 2)

			//Create and populate an output table with the Full set of SEs
			SE_out2015 = CreateTable("SE Output", fy_outpath + "\\SE_Out2015.bin", "FFB", {{"ID", "Integer",8, null,"No"}, {"AB SE", "Real", 16, 0, "No"}, {"BA SE", "Real", 16, 0, "No"}})

			for i = 1 to n_both do

				last_rh = AddRecords(SE_out2015, {"ID", "AB SE", "BA SE"}, {{Both_ID_arr[i], Both_SE_arrAB[i], Both_SE_arrBA[i]}}, )

            	end

			for j = 1 to n_AB_only do

				last_rh = AddRecords(SE_out2015, {"ID", "AB SE"}, {{ABonly_ID_arr[j], ABonly_SE_arr[j]}}, )

            	end

			for k = 1 to n_BA_only do

				last_rh = AddRecords(SE_out2015, {"ID", "BA SE"}, {{BAonly_ID_arr[k], BAonly_SE_arr[k]}}, )

            	end

			//Do the final RMSPE calculation for the Full set
			Both_SE_vecABsum = VectorStatistic(Both_SE_vecAB, "Sum", {"True",, })
			Both_SE_vecBAsum = VectorStatistic(Both_SE_vecBA, "Sum", {"True",, }) 
			ABonly_SE_vecsum = VectorStatistic(ABonly_SE_vec, "Sum", {"True",, })
			BAonly_SE_vecsum = VectorStatistic(BAonly_SE_vec, "Sum", {"True",, })
			Both_Flow_vecABsum = VectorStatistic(Both_Flow_vecAB, "Sum", {"True",, })
			Both_Flow_vecBAsum = VectorStatistic(Both_Flow_vecBA, "Sum", {"True",, })
			ABonly_Flow_vecsum = VectorStatistic(ABonly_Flow_vec, "Sum", {"True",, })
			BAonly_Flow_vecsum = VectorStatistic(BAonly_Flow_vec, "Sum", {"True",, })
			Both_AADT_vecABsum = VectorStatistic(Both_AADT_vecAB, "Sum", {"True",, })
			Both_AADT_vecBAsum = VectorStatistic(Both_AADT_vecBA, "Sum", {"True",, })
			ABonly_AADT_vecsum = VectorStatistic(ABonly_AADT_vec, "Sum", {"True",, })
			BAonly_AADT_vecsum = VectorStatistic(BAonly_AADT_vec, "Sum", {"True",, })

			Total_SE = ABonly_SE_vecsum + BAonly_SE_vecsum + Both_SE_vecABsum + Both_SE_vecBAsum
			Total_Flow = Both_Flow_vecABsum + Both_Flow_vecBAsum + ABonly_Flow_vecsum + BAonly_Flow_vecsum
			Total_Count = n_both + n_AB_only + n_BA_only
			Total_AADT = Both_AADT_vecABsum + Both_AADT_vecBAsum + ABonly_AADT_vecsum + BAonly_AADT_vecsum

			RMSPE_full = (pow((Total_SE)/(Total_Count),.5))/((Total_Flow)/(Total_Count))

			//Do the final RMSPE calculation for the IE set
			// Both_SE_vecABsum_IE = VectorStatistic(Both_SE_vecAB_IE, "Sum", {"True",, })
			// Both_SE_vecBAsum_IE = VectorStatistic(Both_SE_vecBA_IE, "Sum", {"True",, }) 
			// ABonly_SE_vecsum_IE = VectorStatistic(ABonly_SE_vec_IE, "Sum", {"True",, })
			// BAonly_SE_vecsum_IE = VectorStatistic(BAonly_SE_vec_IE, "Sum", {"True",, })
			// Both_Flow_vecABsum_IE = VectorStatistic(Both_Flow_vecAB_IE, "Sum", {"True",, })
			// Both_Flow_vecBAsum_IE = VectorStatistic(Both_Flow_vecBA_IE, "Sum", {"True",, })
			// ABonly_Flow_vecsum_IE = VectorStatistic(ABonly_Flow_vec_IE, "Sum", {"True",, })
			// BAonly_Flow_vecsum_IE = VectorStatistic(BAonly_Flow_vec_IE, "Sum", {"True",, })
			// Both_AADT_vecABsum_IE = VectorStatistic(Both_AADT_vecAB_IE, "Sum", {"True",, })
			// Both_AADT_vecBAsum_IE = VectorStatistic(Both_AADT_vecBA_IE, "Sum", {"True",, })
			// ABonly_AADT_vecsum_IE = VectorStatistic(ABonly_AADT_vec_IE, "Sum", {"True",, })
			// BAonly_AADT_vecsum_IE = VectorStatistic(BAonly_AADT_vec_IE, "Sum", {"True",, })

			// Total_SE_IE = ABonly_SE_vecsum_IE + BAonly_SE_vecsum_IE + Both_SE_vecABsum_IE + Both_SE_vecBAsum_IE
			// Total_Flow_IE = Both_Flow_vecABsum_IE + Both_Flow_vecBAsum_IE + ABonly_Flow_vecsum_IE + BAonly_Flow_vecsum_IE
			// Total_Count_IE = n_both_ie + n_AB_only_ie + n_BA_only_ie
			// Total_AADT_IE = Both_AADT_vecABsum_IE + Both_AADT_vecBAsum_IE + ABonly_AADT_vecsum_IE + BAonly_AADT_vecsum_IE

			// RMSPE_IE = (pow((Total_SE_IE)/(Total_Count_IE),.5))/((Total_Flow_IE)/(Total_Count_IE))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 1
			Both_SE_vecABsum_1 = VectorStatistic(Both_SE_vecAB_1, "Sum", {"True",, })
			Both_SE_vecBAsum_1 = VectorStatistic(Both_SE_vecBA_1, "Sum", {"True",, }) 
			ABonly_SE_vecsum_1 = VectorStatistic(ABonly_SE_vec_1, "Sum", {"True",, })
			BAonly_SE_vecsum_1 = VectorStatistic(BAonly_SE_vec_1, "Sum", {"True",, })
			Both_Flow_vecABsum_1 = VectorStatistic(Both_Flow_vecAB_1, "Sum", {"True",, })
			Both_Flow_vecBAsum_1 = VectorStatistic(Both_Flow_vecBA_1, "Sum", {"True",, })
			ABonly_Flow_vecsum_1 = VectorStatistic(ABonly_Flow_vec_1, "Sum", {"True",, })
			BAonly_Flow_vecsum_1 = VectorStatistic(BAonly_Flow_vec_1, "Sum", {"True",, })
			Both_AADT_vecABsum_1 = VectorStatistic(Both_AADT_vecAB_1, "Sum", {"True",, })
			Both_AADT_vecBAsum_1 = VectorStatistic(Both_AADT_vecBA_1, "Sum", {"True",, })
			ABonly_AADT_vecsum_1 = VectorStatistic(ABonly_AADT_vec_1, "Sum", {"True",, })
			BAonly_AADT_vecsum_1 = VectorStatistic(BAonly_AADT_vec_1, "Sum", {"True",, })

			Total_SE_1 = ABonly_SE_vecsum_1 + BAonly_SE_vecsum_1 + Both_SE_vecABsum_1 + Both_SE_vecBAsum_1
			Total_Flow_1 = Both_Flow_vecABsum_1 + Both_Flow_vecBAsum_1 + ABonly_Flow_vecsum_1 + BAonly_Flow_vecsum_1
			Total_Count_1 = n_both_1 + n_AB_only_1 + n_BA_only_1
			Total_AADT_1 = Both_AADT_vecABsum_1 + Both_AADT_vecBAsum_1 + ABonly_AADT_vecsum_1 + BAonly_AADT_vecsum_1

			RMSPE_1 = (pow((Total_SE_1)/(Total_Count_1),.5))/((Total_Flow_1)/(Total_Count_1))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 2
			Both_SE_vecABsum_2 = VectorStatistic(Both_SE_vecAB_2, "Sum", {"True",, })
			Both_SE_vecBAsum_2 = VectorStatistic(Both_SE_vecBA_2, "Sum", {"True",, }) 
			ABonly_SE_vecsum_2 = VectorStatistic(ABonly_SE_vec_2, "Sum", {"True",, })
			BAonly_SE_vecsum_2 = VectorStatistic(BAonly_SE_vec_2, "Sum", {"True",, })
			Both_Flow_vecABsum_2 = VectorStatistic(Both_Flow_vecAB_2, "Sum", {"True",, })
			Both_Flow_vecBAsum_2 = VectorStatistic(Both_Flow_vecBA_2, "Sum", {"True",, })
			ABonly_Flow_vecsum_2 = VectorStatistic(ABonly_Flow_vec_2, "Sum", {"True",, })
			BAonly_Flow_vecsum_2 = VectorStatistic(BAonly_Flow_vec_2, "Sum", {"True",, })
			Both_AADT_vecABsum_2 = VectorStatistic(Both_AADT_vecAB_2, "Sum", {"True",, })
			Both_AADT_vecBAsum_2 = VectorStatistic(Both_AADT_vecBA_2, "Sum", {"True",, })
			ABonly_AADT_vecsum_2 = VectorStatistic(ABonly_AADT_vec_2, "Sum", {"True",, })
			BAonly_AADT_vecsum_2 = VectorStatistic(BAonly_AADT_vec_2, "Sum", {"True",, })

			Total_AADT_2 = Both_AADT_vecABsum_2 + Both_AADT_vecBAsum_2 + ABonly_AADT_vecsum_2 + BAonly_AADT_vecsum_2

			Total_SE_2 = ABonly_SE_vecsum_2 + BAonly_SE_vecsum_2 + Both_SE_vecABsum_2 + Both_SE_vecBAsum_2
			Total_Flow_2 = Both_Flow_vecABsum_2 + Both_Flow_vecBAsum_2 + ABonly_Flow_vecsum_2 + BAonly_Flow_vecsum_2
			Total_Count_2 = n_both_2 + n_AB_only_2 + n_BA_only_2

			RMSPE_2 = (pow((Total_SE_2)/(Total_Count_2),.5))/((Total_Flow_2)/(Total_Count_2))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 3
			Both_SE_vecABsum_3 = VectorStatistic(Both_SE_vecAB_3, "Sum", {"True",, })
			Both_SE_vecBAsum_3 = VectorStatistic(Both_SE_vecBA_3, "Sum", {"True",, }) 
			ABonly_SE_vecsum_3 = VectorStatistic(ABonly_SE_vec_3, "Sum", {"True",, })
			BAonly_SE_vecsum_3 = VectorStatistic(BAonly_SE_vec_3, "Sum", {"True",, })
			Both_Flow_vecABsum_3 = VectorStatistic(Both_Flow_vecAB_3, "Sum", {"True",, })
			Both_Flow_vecBAsum_3 = VectorStatistic(Both_Flow_vecBA_3, "Sum", {"True",, })
			ABonly_Flow_vecsum_3 = VectorStatistic(ABonly_Flow_vec_3, "Sum", {"True",, })
			BAonly_Flow_vecsum_3 = VectorStatistic(BAonly_Flow_vec_3, "Sum", {"True",, })
			Both_AADT_vecABsum_3 = VectorStatistic(Both_AADT_vecAB_3, "Sum", {"True",, })
			Both_AADT_vecBAsum_3 = VectorStatistic(Both_AADT_vecBA_3, "Sum", {"True",, })
			ABonly_AADT_vecsum_3 = VectorStatistic(ABonly_AADT_vec_3, "Sum", {"True",, })
			BAonly_AADT_vecsum_3 = VectorStatistic(BAonly_AADT_vec_3, "Sum", {"True",, })

			Total_AADT_3 = Both_AADT_vecABsum_3 + Both_AADT_vecBAsum_3 + ABonly_AADT_vecsum_3 + BAonly_AADT_vecsum_3

			Total_SE_3 = ABonly_SE_vecsum_3 + BAonly_SE_vecsum_3 + Both_SE_vecABsum_3 + Both_SE_vecBAsum_3
			Total_Flow_3 = Both_Flow_vecABsum_3 + Both_Flow_vecBAsum_3 + ABonly_Flow_vecsum_3 + BAonly_Flow_vecsum_3
			Total_Count_3 = n_both_3 + n_AB_only_3 + n_BA_only_3

			RMSPE_3 = (pow((Total_SE_3)/(Total_Count_3),.5))/((Total_Flow_3)/(Total_Count_3))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 30
			Both_SE_vecABsum_30 = VectorStatistic(Both_SE_vecAB_30, "Sum", {"True",, })
			Both_SE_vecBAsum_30 = VectorStatistic(Both_SE_vecBA_30, "Sum", {"True",, }) 
			Both_Flow_vecABsum_30 = VectorStatistic(Both_Flow_vecAB_30, "Sum", {"True",, })
			Both_Flow_vecBAsum_30 = VectorStatistic(Both_Flow_vecBA_30, "Sum", {"True",, })
			Both_AADT_vecABsum_30 = VectorStatistic(Both_AADT_vecAB_30, "Sum", {"True",, })
			Both_AADT_vecBAsum_30 = VectorStatistic(Both_AADT_vecBA_30, "Sum", {"True",, })

			Total_AADT_30 = Both_AADT_vecABsum_30 + Both_AADT_vecBAsum_30
			
			Total_SE_30 = Both_SE_vecABsum_30 + Both_SE_vecBAsum_30
			Total_Flow_30 = Both_Flow_vecABsum_30 + Both_Flow_vecBAsum_30
			Total_Count_30 = n_both_30

			RMSPE_30 = (pow((Total_SE_30)/(Total_Count_30),.5))/((Total_Flow_30)/(Total_Count_30))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 40
			Both_SE_vecABsum_40 = VectorStatistic(Both_SE_vecAB_40, "Sum", {"True",, })
			Both_SE_vecBAsum_40 = VectorStatistic(Both_SE_vecBA_40, "Sum", {"True",, }) 
			Both_Flow_vecABsum_40 = VectorStatistic(Both_Flow_vecAB_40, "Sum", {"True",, })
			Both_Flow_vecBAsum_40 = VectorStatistic(Both_Flow_vecBA_40, "Sum", {"True",, })
			Both_AADT_vecABsum_40 = VectorStatistic(Both_AADT_vecAB_40, "Sum", {"True",, })
			Both_AADT_vecBAsum_40 = VectorStatistic(Both_AADT_vecBA_40, "Sum", {"True",, })

			Total_AADT_40 = Both_AADT_vecABsum_40 + Both_AADT_vecBAsum_40

			Total_SE_40 = Both_SE_vecABsum_40 + Both_SE_vecBAsum_40
			Total_Flow_40 = Both_Flow_vecABsum_40 + Both_Flow_vecBAsum_40
			Total_Count_40 = n_both_40

			RMSPE_40 = (pow((Total_SE_40)/(Total_Count_40),.5))/((Total_Flow_40)/(Total_Count_40))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 50+
			Both_SE_vecABsum_50 = VectorStatistic(Both_SE_vecAB_50, "Sum", {"True",, })
			Both_SE_vecBAsum_50 = VectorStatistic(Both_SE_vecBA_50, "Sum", {"True",, }) 
			Both_Flow_vecABsum_50 = VectorStatistic(Both_Flow_vecAB_50, "Sum", {"True",, })
			Both_Flow_vecBAsum_50 = VectorStatistic(Both_Flow_vecBA_50, "Sum", {"True",, })
			Both_AADT_vecABsum_50 = VectorStatistic(Both_AADT_vecAB_50, "Sum", {"True",, })
			Both_AADT_vecBAsum_50 = VectorStatistic(Both_AADT_vecBA_50, "Sum", {"True",, })

			Total_AADT_50 = Both_AADT_vecABsum_50 + Both_AADT_vecBAsum_50

			Total_SE_50 = Both_SE_vecABsum_50 + Both_SE_vecBAsum_50
			Total_Flow_50 = Both_Flow_vecABsum_50 + Both_Flow_vecBAsum_50
			Total_Count_50 = n_both_50

			RMSPE_50 = (pow((Total_SE_50)/(Total_Count_50),.5))/((Total_Flow_50)/(Total_Count_50))

			RMSPE_out2015 = CreateTable("RMSPE Outputs", fy_outpath + "\\RMSPE_Outputs2015.bin", "FFB", {{"Set", "String", 20, null, "No"}, {"Count", "Integer", 12, null, "No"}, {"Sum of SEs", "Real", 16, 0, "No"}, {"Sum of Flows", "Real", 16, 0, "No"}, {"Sum of AADTs", "Real", 16, 0, "No"}, {"RMSPE", "Real", 12, 3, "No"}})

			full_rh = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Full", Total_Count, Total_SE, Total_Flow, Total_AADT, RMSPE_full}}, )
			ie_rh = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Int_Ext", Total_Count_IE, Total_SE_IE, Total_Flow_IE, Total_AADT_IE, RMSPE_IE}}, )
			rh_1 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 1", Total_Count_1, Total_SE_1, Total_Flow_1, Total_AADT_1, RMSPE_1}}, )
			rh_2 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 2", Total_Count_2, Total_SE_2, Total_Flow_2, Total_AADT_2, RMSPE_2}}, )
			rh_3 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 3", Total_Count_3, Total_SE_3, Total_Flow_3, Total_AADT_3, RMSPE_3}}, )
			rh_30 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 30", Total_Count_30, Total_SE_30, Total_Flow_30, Total_AADT_30, RMSPE_30}}, )
			rh_40 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 40", Total_Count_40, Total_SE_40, Total_Flow_40, Total_AADT_40, RMSPE_40}}, )
				
			CloseView(RMSPE_out2015)
			CloseView(FlowViewFY)
			CloseView(FinalViewFY)
				
			end

		if period = 9 then do
			
			//Open Link Flow Table and join it to the link layer table
			FlowViewFY  = OpenTable("FlowViewFY", "FFB", {fy_outpath + "\\MMA_LinkFlowFY.bin"}, )
			FinalViewFY = JoinViews("FinalViewFY", link_layer_info[11] + "." + "ID", FlowViewFY + "." + "ID1",)
			
			SelectFromNetwork("FY Links", "Several", fynet_handle, {{"Include", "All"}})
			
			//Fill the 2019 flow fields into the link layer
			Opts = null
			Opts.Input.[Dataview Set] = {{link_layer_info[10] + "|" + link_layer_info[11], "FlowViewFY", {"ID"}, {"ID1"}}, "FinalViewFY"}
			Opts.Global.Fields = {link_layer_info[11] + ".Tot_Flow2019", link_layer_info[11] + ".AB_Flow2019", link_layer_info[11] + ".BA_Flow2019"}
			Opts.Global.Method = "Formula"
			Opts.Global.Parameter = {"[FlowViewFY].Tot_Flow", "[FlowViewFY].AB_Flow", "[FlowViewFY].BA_Flow"}
			ret_value_filldat5 = RunMacro("TCB Run Operation", "Fill Dataview", Opts, &Ret)
		
			//Calculate the RMSPE for the 2019 run
			//Create RMSPE Selection Sets, limited to those links that have a traffic count, and whose flow is greater than flowmin
			flowmin = 500
			flowmin_str = R2S(flowmin)

			//Selection sets for the Full set of links
			qryboth_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("Both RMSPE Set", "Several", qryboth_RMSPE)
			qryABonly_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2019 > " + flowmin_str
			SelectByQuery("AB Only RMSPE Set", "Several", qryABonly_RMSPE)
			qryBAonly_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and [2019_AB_AADT] = null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("BA Only RMSPE Set", "Several", qryBAonly_RMSPE)

			//Selection sets for the internal-external links
			// qryboth_RMSPE_IE = "Select * where [Int_Ext Link] = 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			// SelectByQuery("Both IE RMSPE Set", "Several", qryboth_RMSPE_IE)
			// qryABonly_RMSPE_IE = "Select * where [Int_Ext Link] = 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2019 > " + flowmin_str
			// SelectByQuery("AB Only IE RMSPE Set", "Several", qryABonly_RMSPE_IE)
			// qryBAonly_RMSPE_IE = "Select * where [Int_Ext Link] = 1 and ValidforRMSPE = 1 and [2019_AB_AADT] = null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			// SelectByQuery("BA Only IE RMSPE Set", "Several", qryBAonly_RMSPE_IE)

			//Selection sets for AOT Functional Class 1
			qryboth_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("Both 1 RMSPE Set", "Several", qryboth_RMSPE_1)
			qryABonly_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2019 > " + flowmin_str
			SelectByQuery("AB Only 1 RMSPE Set", "Several", qryABonly_RMSPE_1)
			qryBAonly_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] = null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("BA Only 1 RMSPE Set", "Several", qryBAonly_RMSPE_1)

			//Selection sets for AOT Functional Class 2
			qryboth_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("Both 2 RMSPE Set", "Several", qryboth_RMSPE_2)
			qryABonly_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2019 > " + flowmin_str
			SelectByQuery("AB Only 2 RMSPE Set", "Several", qryABonly_RMSPE_2)
			qryBAonly_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] = null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("BA Only 2 RMSPE Set", "Several", qryBAonly_RMSPE_2)

			//Selection sets for AOT Functional Class 3
			qryboth_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("Both 3 RMSPE Set", "Several", qryboth_RMSPE_3)
			qryABonly_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] = null and [" + link_layer_info[11] + "].AB_Flow2019 > " + flowmin_str
			SelectByQuery("AB Only 3 RMSPE Set", "Several", qryABonly_RMSPE_3)
			qryBAonly_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] = null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("BA Only 3 RMSPE Set", "Several", qryBAonly_RMSPE_3)

			//Selection sets for AOT Functional Class 30
			qryboth_RMSPE_30 = "Select * where [AOT_Func_Class] > 29 and [AOT_Func_Class] < 40 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("Both 30 RMSPE Set", "Several", qryboth_RMSPE_30)

			//Selection sets for AOT Functional Class 40
			qryboth_RMSPE_40 = "Select * where [AOT_Func_Class] > 39 and [AOT_Func_Class] < 50 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("Both 40 RMSPE Set", "Several", qryboth_RMSPE_40)

			//Selection sets for AOT Functional Class 50+
			qryboth_RMSPE_50 = "Select * where [AOT_Func_Class] > 50 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and [2019_AB_AADT] <> null and [2019_BA_AADT] <> null and [" + link_layer_info[11] + "].BA_Flow2019 > " + flowmin_str
			SelectByQuery("Both 50 RMSPE Set", "Several", qryboth_RMSPE_50)

			n_both = GetSetCount("Both RMSPE Set")
			n_AB_only = GetSetCount("AB Only RMSPE Set")
			n_BA_only = GetSetCount("BA Only RMSPE Set")

			// n_both_ie = GetSetCount("Both IE RMSPE Set")
			// n_AB_only_ie = GetSetCount("AB Only IE RMSPE Set")
			// n_BA_only_ie = GetSetCount("BA Only IE RMSPE Set")

			n_both_1 = GetSetCount("Both 1 RMSPE Set")
			n_AB_only_1 = GetSetCount("AB Only 1 RMSPE Set")
			n_BA_only_1 = GetSetCount("BA Only 1 RMSPE Set")
			n_both_2 = GetSetCount("Both 2 RMSPE Set")
			n_AB_only_2 = GetSetCount("AB Only 2 RMSPE Set")
			n_BA_only_2 = GetSetCount("BA Only 2 RMSPE Set")
			n_both_3 = GetSetCount("Both 3 RMSPE Set")
			n_AB_only_3 = GetSetCount("AB Only 3 RMSPE Set")
			n_BA_only_3 = GetSetCount("BA Only 3 RMSPE Set")
			n_both_30 = GetSetCount("Both 30 RMSPE Set")
			n_both_40 = GetSetCount("Both 40 RMSPE Set")

			//Get vectors for AADT fields for the Full set
			Both_AADT_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			Both_AADT_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)
			ABonly_AADT_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			BAonly_AADT_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)

			//Get vectors for flow fields for the Full set
			Both_Flow_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			Both_Flow_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[BA_Flow2019]",)
			ABonly_Flow_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			BAonly_Flow_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links].[BA_Flow2019]",)

			//Get vectors for AADT fields for IE links
			// Both_AADT_vecAB_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			// Both_AADT_vecBA_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)
			// ABonly_AADT_vec_IE = GetDataVector(link_layer_info[11] + "|AB Only IE RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			// BAonly_AADT_vec_IE = GetDataVector(link_layer_info[11] + "|BA Only IE RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)

			// //Get vectors for flow fields for IE links
			// Both_Flow_vecAB_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			// Both_Flow_vecBA_IE = GetDataVector(link_layer_info[11] + "|Both IE RMSPE Set", "[VT Region Links].[BA_Flow2019]",)
			// ABonly_Flow_vec_IE = GetDataVector(link_layer_info[11] + "|AB Only IE RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			// BAonly_Flow_vec_IE = GetDataVector(link_layer_info[11] + "|BA Only IE RMSPE Set", "[VT Region Links].[BA_Flow2019]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 1
			Both_AADT_vecAB_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			Both_AADT_vecBA_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)
			ABonly_AADT_vec_1 = GetDataVector(link_layer_info[11] + "|AB Only 1 RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			BAonly_AADT_vec_1 = GetDataVector(link_layer_info[11] + "|BA Only 1 RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functiona Class = 1
			Both_Flow_vecAB_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			Both_Flow_vecBA_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links].[BA_Flow2019]",)
			ABonly_Flow_vec_1 = GetDataVector(link_layer_info[11] + "|AB Only 1 RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			BAonly_Flow_vec_1 = GetDataVector(link_layer_info[11] + "|BA Only 1 RMSPE Set", "[VT Region Links].[BA_Flow2019]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 2
			Both_AADT_vecAB_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			Both_AADT_vecBA_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)
			ABonly_AADT_vec_2 = GetDataVector(link_layer_info[11] + "|AB Only 2 RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			BAonly_AADT_vec_2 = GetDataVector(link_layer_info[11] + "|BA Only 2 RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 2
			Both_Flow_vecAB_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			Both_Flow_vecBA_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links].[BA_Flow2019]",)
			ABonly_Flow_vec_2 = GetDataVector(link_layer_info[11] + "|AB Only 2 RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			BAonly_Flow_vec_2 = GetDataVector(link_layer_info[11] + "|BA Only 2 RMSPE Set", "[VT Region Links].[BA_Flow2019]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 3
			Both_AADT_vecAB_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			Both_AADT_vecBA_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)
			ABonly_AADT_vec_3 = GetDataVector(link_layer_info[11] + "|AB Only 3 RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			BAonly_AADT_vec_3 = GetDataVector(link_layer_info[11] + "|BA Only 3 RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 3
			Both_Flow_vecAB_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			Both_Flow_vecBA_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links].[BA_Flow2019]",)
			ABonly_Flow_vec_3 = GetDataVector(link_layer_info[11] + "|AB Only 3 RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			BAonly_Flow_vec_3 = GetDataVector(link_layer_info[11] + "|BA Only 3 RMSPE Set", "[VT Region Links].[BA_Flow2019]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 30
			Both_AADT_vecAB_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			Both_AADT_vecBA_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 30
			Both_Flow_vecAB_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			Both_Flow_vecBA_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links].[BA_Flow2019]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 40
			Both_AADT_vecAB_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			Both_AADT_vecBA_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 40
			Both_Flow_vecAB_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			Both_Flow_vecBA_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links].[BA_Flow2019]",)

			//Get vectors for AADT fields for Internal links with AOT Functional Class = 50+
			Both_AADT_vecAB_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			Both_AADT_vecBA_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)

			//Get vectors for both flow fields for Internal links with AOT Functional Class = 50+
			Both_Flow_vecAB_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			Both_Flow_vecBA_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links].[BA_Flow2019]",)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the Full set
			Both_SE_vecAB = pow((Both_AADT_vecAB - Both_Flow_vecAB), 2)
			Both_SE_vecBA = pow((Both_AADT_vecBA - Both_Flow_vecBA), 2)
			ABonly_SE_vec = pow((ABonly_AADT_vec - ABonly_Flow_vec), 2)
			BAonly_SE_vec = pow((BAonly_AADT_vec - BAonly_Flow_vec), 2)

			Both_SE_arrAB = V2A(Both_SE_vecAB)
			Both_SE_arrBA = V2A(Both_SE_vecBA)
			ABonly_SE_arr = V2A(ABonly_SE_vec)
			BAonly_SE_arr = V2A(BAonly_SE_vec)

			Both_ID_vec = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[ID]",)
			ABonly_ID_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[ID]",)
			BAonly_ID_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[ID]",)

			Both_ID_arr = V2A(Both_ID_vec)
			ABonly_ID_arr = V2A(ABonly_ID_vec)
			BAonly_ID_arr = V2A(BAonly_ID_vec)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the IE set
			// Both_SE_vecAB_IE = pow((Both_AADT_vecAB_IE - Both_Flow_vecAB_IE), 2)
			// Both_SE_vecBA_IE = pow((Both_AADT_vecBA_IE - Both_Flow_vecBA_IE), 2)
			// ABonly_SE_vec_IE = pow((ABonly_AADT_vec_IE - ABonly_Flow_vec_IE), 2)
			// BAonly_SE_vec_IE = pow((BAonly_AADT_vec_IE - BAonly_Flow_vec_IE), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 1
			Both_SE_vecAB_1 = pow((Both_AADT_vecAB_1 - Both_Flow_vecAB_1), 2)
			Both_SE_vecBA_1 = pow((Both_AADT_vecBA_1 - Both_Flow_vecBA_1), 2)
			ABonly_SE_vec_1 = pow((ABonly_AADT_vec_1 - ABonly_Flow_vec_1), 2)
			BAonly_SE_vec_1 = pow((BAonly_AADT_vec_1 - BAonly_Flow_vec_1), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 2
			Both_SE_vecAB_2 = pow((Both_AADT_vecAB_2 - Both_Flow_vecAB_2), 2)
			Both_SE_vecBA_2 = pow((Both_AADT_vecBA_2 - Both_Flow_vecBA_2), 2)
			ABonly_SE_vec_2 = pow((ABonly_AADT_vec_2 - ABonly_Flow_vec_2), 2)
			BAonly_SE_vec_2 = pow((BAonly_AADT_vec_2 - BAonly_Flow_vec_2), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 3
			Both_SE_vecAB_3 = pow((Both_AADT_vecAB_3 - Both_Flow_vecAB_3), 2)
			Both_SE_vecBA_3 = pow((Both_AADT_vecBA_3 - Both_Flow_vecBA_3), 2)
			ABonly_SE_vec_3 = pow((ABonly_AADT_vec_3 - ABonly_Flow_vec_3), 2)
			BAonly_SE_vec_3 = pow((BAonly_AADT_vec_3 - BAonly_Flow_vec_3), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 30
			Both_SE_vecAB_30 = pow((Both_AADT_vecAB_30 - Both_Flow_vecAB_30), 2)
			Both_SE_vecBA_30 = pow((Both_AADT_vecBA_30 - Both_Flow_vecBA_30), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 40
			Both_SE_vecAB_40 = pow((Both_AADT_vecAB_40 - Both_Flow_vecAB_40), 2)
			Both_SE_vecBA_40 = pow((Both_AADT_vecBA_40 - Both_Flow_vecBA_40), 2)

			//Calculate the squared errors (the first part of the RMSPE calculation) for the set with AOT Functional Class = 50+
			Both_SE_vecAB_50 = pow((Both_AADT_vecAB_50 - Both_Flow_vecAB_50), 2)
			Both_SE_vecBA_50 = pow((Both_AADT_vecBA_50 - Both_Flow_vecBA_50), 2)

			//Create and populate an output table with the Full set of SEs
			SE_out2019 = CreateTable("SE Output", fy_outpath + "\\SE_Out2019.bin", "FFB", {{"ID", "Integer",8, null,"No"}, {"AB SE", "Real", 16, 0, "No"}, {"BA SE", "Real", 16, 0, "No"}})

			for i = 1 to n_both do

				last_rh = AddRecords(SE_out2019, {"ID", "AB SE", "BA SE"}, {{Both_ID_arr[i], Both_SE_arrAB[i], Both_SE_arrBA[i]}}, )

            	end

			for j = 1 to n_AB_only do

				last_rh = AddRecords(SE_out2019, {"ID", "AB SE"}, {{ABonly_ID_arr[j], ABonly_SE_arr[j]}}, )

            	end

			for k = 1 to n_BA_only do

				last_rh = AddRecords(SE_out2019, {"ID", "BA SE"}, {{BAonly_ID_arr[k], BAonly_SE_arr[k]}}, )

            	end

			//Do the final RMSPE calculation for the Full set
			Both_SE_vecABsum = VectorStatistic(Both_SE_vecAB, "Sum", {"True",, })
			Both_SE_vecBAsum = VectorStatistic(Both_SE_vecBA, "Sum", {"True",, }) 
			ABonly_SE_vecsum = VectorStatistic(ABonly_SE_vec, "Sum", {"True",, })
			BAonly_SE_vecsum = VectorStatistic(BAonly_SE_vec, "Sum", {"True",, })
			Both_Flow_vecABsum = VectorStatistic(Both_Flow_vecAB, "Sum", {"True",, })
			Both_Flow_vecBAsum = VectorStatistic(Both_Flow_vecBA, "Sum", {"True",, })
			ABonly_Flow_vecsum = VectorStatistic(ABonly_Flow_vec, "Sum", {"True",, })
			BAonly_Flow_vecsum = VectorStatistic(BAonly_Flow_vec, "Sum", {"True",, })
			Both_AADT_vecABsum = VectorStatistic(Both_AADT_vecAB, "Sum", {"True",, })
			Both_AADT_vecBAsum = VectorStatistic(Both_AADT_vecBA, "Sum", {"True",, })
			ABonly_AADT_vecsum = VectorStatistic(ABonly_AADT_vec, "Sum", {"True",, })
			BAonly_AADT_vecsum = VectorStatistic(BAonly_AADT_vec, "Sum", {"True",, })

			Total_SE = ABonly_SE_vecsum + BAonly_SE_vecsum + Both_SE_vecABsum + Both_SE_vecBAsum
			Total_Flow = Both_Flow_vecABsum + Both_Flow_vecBAsum + ABonly_Flow_vecsum + BAonly_Flow_vecsum
			Total_Count = n_both + n_AB_only + n_BA_only
			Total_AADT = Both_AADT_vecABsum + Both_AADT_vecBAsum + ABonly_AADT_vecsum + BAonly_AADT_vecsum

			RMSPE_full = (pow((Total_SE)/(Total_Count),.5))/((Total_Flow)/(Total_Count))

			//Do the final RMSPE calculation for the IE set
			// Both_SE_vecABsum_IE = VectorStatistic(Both_SE_vecAB_IE, "Sum", {"True",, })
			// Both_SE_vecBAsum_IE = VectorStatistic(Both_SE_vecBA_IE, "Sum", {"True",, }) 
			// ABonly_SE_vecsum_IE = VectorStatistic(ABonly_SE_vec_IE, "Sum", {"True",, })
			// BAonly_SE_vecsum_IE = VectorStatistic(BAonly_SE_vec_IE, "Sum", {"True",, })
			// Both_Flow_vecABsum_IE = VectorStatistic(Both_Flow_vecAB_IE, "Sum", {"True",, })
			// Both_Flow_vecBAsum_IE = VectorStatistic(Both_Flow_vecBA_IE, "Sum", {"True",, })
			// ABonly_Flow_vecsum_IE = VectorStatistic(ABonly_Flow_vec_IE, "Sum", {"True",, })
			// BAonly_Flow_vecsum_IE = VectorStatistic(BAonly_Flow_vec_IE, "Sum", {"True",, })
			// Both_AADT_vecABsum_IE = VectorStatistic(Both_AADT_vecAB_IE, "Sum", {"True",, })
			// Both_AADT_vecBAsum_IE = VectorStatistic(Both_AADT_vecBA_IE, "Sum", {"True",, })
			// ABonly_AADT_vecsum_IE = VectorStatistic(ABonly_AADT_vec_IE, "Sum", {"True",, })
			// BAonly_AADT_vecsum_IE = VectorStatistic(BAonly_AADT_vec_IE, "Sum", {"True",, })

			// Total_SE_IE = ABonly_SE_vecsum_IE + BAonly_SE_vecsum_IE + Both_SE_vecABsum_IE + Both_SE_vecBAsum_IE
			// Total_Flow_IE = Both_Flow_vecABsum_IE + Both_Flow_vecBAsum_IE + ABonly_Flow_vecsum_IE + BAonly_Flow_vecsum_IE
			// Total_Count_IE = n_both_ie + n_AB_only_ie + n_BA_only_ie
			// Total_AADT_IE = Both_AADT_vecABsum_IE + Both_AADT_vecBAsum_IE + ABonly_AADT_vecsum_IE + BAonly_AADT_vecsum_IE

			// RMSPE_IE = (pow((Total_SE_IE)/(Total_Count_IE),.5))/((Total_Flow_IE)/(Total_Count_IE))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 1
			Both_SE_vecABsum_1 = VectorStatistic(Both_SE_vecAB_1, "Sum", {"True",, })
			Both_SE_vecBAsum_1 = VectorStatistic(Both_SE_vecBA_1, "Sum", {"True",, }) 
			ABonly_SE_vecsum_1 = VectorStatistic(ABonly_SE_vec_1, "Sum", {"True",, })
			BAonly_SE_vecsum_1 = VectorStatistic(BAonly_SE_vec_1, "Sum", {"True",, })
			Both_Flow_vecABsum_1 = VectorStatistic(Both_Flow_vecAB_1, "Sum", {"True",, })
			Both_Flow_vecBAsum_1 = VectorStatistic(Both_Flow_vecBA_1, "Sum", {"True",, })
			ABonly_Flow_vecsum_1 = VectorStatistic(ABonly_Flow_vec_1, "Sum", {"True",, })
			BAonly_Flow_vecsum_1 = VectorStatistic(BAonly_Flow_vec_1, "Sum", {"True",, })
			Both_AADT_vecABsum_1 = VectorStatistic(Both_AADT_vecAB_1, "Sum", {"True",, })
			Both_AADT_vecBAsum_1 = VectorStatistic(Both_AADT_vecBA_1, "Sum", {"True",, })
			ABonly_AADT_vecsum_1 = VectorStatistic(ABonly_AADT_vec_1, "Sum", {"True",, })
			BAonly_AADT_vecsum_1 = VectorStatistic(BAonly_AADT_vec_1, "Sum", {"True",, })

			Total_SE_1 = ABonly_SE_vecsum_1 + BAonly_SE_vecsum_1 + Both_SE_vecABsum_1 + Both_SE_vecBAsum_1
			Total_Flow_1 = Both_Flow_vecABsum_1 + Both_Flow_vecBAsum_1 + ABonly_Flow_vecsum_1 + BAonly_Flow_vecsum_1
			Total_Count_1 = n_both_1 + n_AB_only_1 + n_BA_only_1
			Total_AADT_1 = Both_AADT_vecABsum_1 + Both_AADT_vecBAsum_1 + ABonly_AADT_vecsum_1 + BAonly_AADT_vecsum_1

			RMSPE_1 = (pow((Total_SE_1)/(Total_Count_1),.5))/((Total_Flow_1)/(Total_Count_1))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 2
			Both_SE_vecABsum_2 = VectorStatistic(Both_SE_vecAB_2, "Sum", {"True",, })
			Both_SE_vecBAsum_2 = VectorStatistic(Both_SE_vecBA_2, "Sum", {"True",, }) 
			ABonly_SE_vecsum_2 = VectorStatistic(ABonly_SE_vec_2, "Sum", {"True",, })
			BAonly_SE_vecsum_2 = VectorStatistic(BAonly_SE_vec_2, "Sum", {"True",, })
			Both_Flow_vecABsum_2 = VectorStatistic(Both_Flow_vecAB_2, "Sum", {"True",, })
			Both_Flow_vecBAsum_2 = VectorStatistic(Both_Flow_vecBA_2, "Sum", {"True",, })
			ABonly_Flow_vecsum_2 = VectorStatistic(ABonly_Flow_vec_2, "Sum", {"True",, })
			BAonly_Flow_vecsum_2 = VectorStatistic(BAonly_Flow_vec_2, "Sum", {"True",, })
			Both_AADT_vecABsum_2 = VectorStatistic(Both_AADT_vecAB_2, "Sum", {"True",, })
			Both_AADT_vecBAsum_2 = VectorStatistic(Both_AADT_vecBA_2, "Sum", {"True",, })
			ABonly_AADT_vecsum_2 = VectorStatistic(ABonly_AADT_vec_2, "Sum", {"True",, })
			BAonly_AADT_vecsum_2 = VectorStatistic(BAonly_AADT_vec_2, "Sum", {"True",, })

			Total_AADT_2 = Both_AADT_vecABsum_2 + Both_AADT_vecBAsum_2 + ABonly_AADT_vecsum_2 + BAonly_AADT_vecsum_2

			Total_SE_2 = ABonly_SE_vecsum_2 + BAonly_SE_vecsum_2 + Both_SE_vecABsum_2 + Both_SE_vecBAsum_2
			Total_Flow_2 = Both_Flow_vecABsum_2 + Both_Flow_vecBAsum_2 + ABonly_Flow_vecsum_2 + BAonly_Flow_vecsum_2
			Total_Count_2 = n_both_2 + n_AB_only_2 + n_BA_only_2

			RMSPE_2 = (pow((Total_SE_2)/(Total_Count_2),.5))/((Total_Flow_2)/(Total_Count_2))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 3
			Both_SE_vecABsum_3 = VectorStatistic(Both_SE_vecAB_3, "Sum", {"True",, })
			Both_SE_vecBAsum_3 = VectorStatistic(Both_SE_vecBA_3, "Sum", {"True",, }) 
			ABonly_SE_vecsum_3 = VectorStatistic(ABonly_SE_vec_3, "Sum", {"True",, })
			BAonly_SE_vecsum_3 = VectorStatistic(BAonly_SE_vec_3, "Sum", {"True",, })
			Both_Flow_vecABsum_3 = VectorStatistic(Both_Flow_vecAB_3, "Sum", {"True",, })
			Both_Flow_vecBAsum_3 = VectorStatistic(Both_Flow_vecBA_3, "Sum", {"True",, })
			ABonly_Flow_vecsum_3 = VectorStatistic(ABonly_Flow_vec_3, "Sum", {"True",, })
			BAonly_Flow_vecsum_3 = VectorStatistic(BAonly_Flow_vec_3, "Sum", {"True",, })
			Both_AADT_vecABsum_3 = VectorStatistic(Both_AADT_vecAB_3, "Sum", {"True",, })
			Both_AADT_vecBAsum_3 = VectorStatistic(Both_AADT_vecBA_3, "Sum", {"True",, })
			ABonly_AADT_vecsum_3 = VectorStatistic(ABonly_AADT_vec_3, "Sum", {"True",, })
			BAonly_AADT_vecsum_3 = VectorStatistic(BAonly_AADT_vec_3, "Sum", {"True",, })

			Total_AADT_3 = Both_AADT_vecABsum_3 + Both_AADT_vecBAsum_3 + ABonly_AADT_vecsum_3 + BAonly_AADT_vecsum_3

			Total_SE_3 = ABonly_SE_vecsum_3 + BAonly_SE_vecsum_3 + Both_SE_vecABsum_3 + Both_SE_vecBAsum_3
			Total_Flow_3 = Both_Flow_vecABsum_3 + Both_Flow_vecBAsum_3 + ABonly_Flow_vecsum_3 + BAonly_Flow_vecsum_3
			Total_Count_3 = n_both_3 + n_AB_only_3 + n_BA_only_3

			RMSPE_3 = (pow((Total_SE_3)/(Total_Count_3),.5))/((Total_Flow_3)/(Total_Count_3))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 30
			Both_SE_vecABsum_30 = VectorStatistic(Both_SE_vecAB_30, "Sum", {"True",, })
			Both_SE_vecBAsum_30 = VectorStatistic(Both_SE_vecBA_30, "Sum", {"True",, }) 
			Both_Flow_vecABsum_30 = VectorStatistic(Both_Flow_vecAB_30, "Sum", {"True",, })
			Both_Flow_vecBAsum_30 = VectorStatistic(Both_Flow_vecBA_30, "Sum", {"True",, })
			Both_AADT_vecABsum_30 = VectorStatistic(Both_AADT_vecAB_30, "Sum", {"True",, })
			Both_AADT_vecBAsum_30 = VectorStatistic(Both_AADT_vecBA_30, "Sum", {"True",, })

			Total_AADT_30 = Both_AADT_vecABsum_30 + Both_AADT_vecBAsum_30
			
			Total_SE_30 = Both_SE_vecABsum_30 + Both_SE_vecBAsum_30
			Total_Flow_30 = Both_Flow_vecABsum_30 + Both_Flow_vecBAsum_30
			Total_Count_30 = n_both_30

			RMSPE_30 = (pow((Total_SE_30)/(Total_Count_30),.5))/((Total_Flow_30)/(Total_Count_30))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 40
			Both_SE_vecABsum_40 = VectorStatistic(Both_SE_vecAB_40, "Sum", {"True",, })
			Both_SE_vecBAsum_40 = VectorStatistic(Both_SE_vecBA_40, "Sum", {"True",, }) 
			Both_Flow_vecABsum_40 = VectorStatistic(Both_Flow_vecAB_40, "Sum", {"True",, })
			Both_Flow_vecBAsum_40 = VectorStatistic(Both_Flow_vecBA_40, "Sum", {"True",, })
			Both_AADT_vecABsum_40 = VectorStatistic(Both_AADT_vecAB_40, "Sum", {"True",, })
			Both_AADT_vecBAsum_40 = VectorStatistic(Both_AADT_vecBA_40, "Sum", {"True",, })

			Total_AADT_40 = Both_AADT_vecABsum_40 + Both_AADT_vecBAsum_40

			Total_SE_40 = Both_SE_vecABsum_40 + Both_SE_vecBAsum_40
			Total_Flow_40 = Both_Flow_vecABsum_40 + Both_Flow_vecBAsum_40
			Total_Count_40 = n_both_40

			RMSPE_40 = (pow((Total_SE_40)/(Total_Count_40),.5))/((Total_Flow_40)/(Total_Count_40))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 50+
			Both_SE_vecABsum_50 = VectorStatistic(Both_SE_vecAB_50, "Sum", {"True",, })
			Both_SE_vecBAsum_50 = VectorStatistic(Both_SE_vecBA_50, "Sum", {"True",, }) 
			Both_Flow_vecABsum_50 = VectorStatistic(Both_Flow_vecAB_50, "Sum", {"True",, })
			Both_Flow_vecBAsum_50 = VectorStatistic(Both_Flow_vecBA_50, "Sum", {"True",, })
			Both_AADT_vecABsum_50 = VectorStatistic(Both_AADT_vecAB_50, "Sum", {"True",, })
			Both_AADT_vecBAsum_50 = VectorStatistic(Both_AADT_vecBA_50, "Sum", {"True",, })

			Total_AADT_50 = Both_AADT_vecABsum_50 + Both_AADT_vecBAsum_50

			Total_SE_50 = Both_SE_vecABsum_50 + Both_SE_vecBAsum_50
			Total_Flow_50 = Both_Flow_vecABsum_50 + Both_Flow_vecBAsum_50
			Total_Count_50 = n_both_50

			RMSPE_50 = (pow((Total_SE_50)/(Total_Count_50),.5))/((Total_Flow_50)/(Total_Count_50))

			RMSPE_out2019 = CreateTable("RMSPE Outputs", fy_outpath + "\\RMSPE_Outputs2019.bin", "FFB", {{"Set", "String", 20, null, "No"}, {"Count", "Integer", 12, null, "No"}, {"Sum of SEs", "Real", 16, 0, "No"}, {"Sum of Flows", "Real", 16, 0, "No"}, {"Sum of AADTs", "Real", 16, 0, "No"}, {"RMSPE", "Real", 12, 3, "No"}})

			full_rh = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Full", Total_Count, Total_SE, Total_Flow, Total_AADT, RMSPE_full}}, )
			ie_rh = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Int_Ext", Total_Count_IE, Total_SE_IE, Total_Flow_IE, Total_AADT_IE, RMSPE_IE}}, )
			rh_1 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 1", Total_Count_1, Total_SE_1, Total_Flow_1, Total_AADT_1, RMSPE_1}}, )
			rh_2 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 2", Total_Count_2, Total_SE_2, Total_Flow_2, Total_AADT_2, RMSPE_2}}, )
			rh_3 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 3", Total_Count_3, Total_SE_3, Total_Flow_3, Total_AADT_3, RMSPE_3}}, )
			rh_30 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 30", Total_Count_30, Total_SE_30, Total_Flow_30, Total_AADT_30, RMSPE_30}}, )
			rh_40 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 40", Total_Count_40, Total_SE_40, Total_Flow_40, Total_AADT_40, RMSPE_40}}, )
			rh_50 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 50", Total_Count_50, Total_SE_50, Total_Flow_50, Total_AADT_50, RMSPE_50}}, )
				
			CloseView(RMSPE_out2019)
			CloseView(FlowViewFY)
			CloseView(FinalViewFY)
				
			end
		
        //Close everything and void Options
        maps = GetMapNames()
        for i = 1 to maps.length do
            CloseMap(maps[i])
            end

        vws = GetViewNames()
        for i = 1 to vws.length do
            CloseView(vws[i])
            end
            
        Opts = null
		
		end

endMacro