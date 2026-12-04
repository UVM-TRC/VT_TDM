Macro "Assignment" (new_path, out_path, vtm_map, forecast, period, dist_coeffs, conv, base)

	RunMacro("TCB Init")
	
	om7 = OpenMap(vtm_map, { })

	//Get necessary info on TAZ layer
	taz_layer_info = GetLayerInfo("Vermont TAZs")
	
	main_path = SplitPath(dist_coeffs)
	input_dir = main_path[1] + main_path[2]
	
	//Base-year assigment
	
	if forecast = 0 then do

		//Get a handle on the Gravity output matrix and create the currency to use for the assignment
		if base = 2010 then do
			gravity_out = OpenMatrix(out_path + "\\Base_Year_2010\\Gravity_Raw.mtx", )
			SetMapNetworkFileName(om7, input_dir + "2010modelnet.net")
			end
		else do
			gravity_out = OpenMatrix(out_path + "\\Base_Year_Update_2022\\Gravity_Raw.mtx", )
			SetMapNetworkFileName(om7, input_dir + "2020modelnet.net")
			end

		nodeid_mc_array = CreateMatrixCurrencies(gravity_out, "Row ID's", "Col ID's",)

		//Open the necessary GIS and network files

		link_layer_info = GetLayerInfo("VT Region Links")
		link_path = SplitPath(link_layer_info[10])

		//Run the MMA assignment
		Opts = null
		Opts.Input.Database = link_layer_info[10]
		if base = 2010 then do
			Opts.Input.Network = input_dir + "2010modelnet.net"
			Opts.Output.[Flow Table] = out_path + "\\Base_Year_2010\\MMA_LinkFlow.bin"
			Opts.Output.[Iteration Log] = out_path + "\\Base_Year_2010\\MMA_IterationLog.bin"
			end
		else do
			Opts.Input.Network = input_dir + "2020modelnet.net"
			Opts.Output.[Flow Table] = out_path + "\\Base_Year_Update_2022\\MMA_LinkFlow.bin"
			Opts.Output.[Iteration Log] = out_path + "\\Base_Year_Update_2022\\MMA_IterationLog.bin"
			end
		Opts.Input.[OD Matrix Currency] = nodeid_mc_array.[HBW_SD]
		Opts.Input.[Exclusion Link Sets] = {{link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Trucks", "Select * where NoTrucks = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}}
		Opts.Field.[Turn Attributes] = { , , , , , , , }
		Opts.Field.[Class Names] = {"TRUCK_VTs", "PassCar_VTs_A", "PassCar_VTs_B", "PassCar_VTs_C", "PassCar_VTs_D", "PassCar_VTs_E", "PassCar_VTs_F", "PassCar_VTs_G"}
		Opts.Field.[Operating Cost Fields] = {"None", "None", "None", "None", "None", "None", "None", "None"}
		Opts.Field.[PCE Fields] = {"None", "None", "None", "None", "None", "None", "None", "None"}
		Opts.Field.[VDF Fld Names] = {"FF_Time", "Daily_Cap", "Alpha", "Beta", "None"}
		Opts.Global.[Load Method] = "UE"
		Opts.Global.[Loading Multiplier] = 1
		Opts.Global.Convergence = conv
		Opts.Global.Iterations = 500
		Opts.Global.[Number of Classes] = 8
		Opts.Global.[Class PCEs] = {1.5, 1, 1, 1, 1, 1, 1, 1}
		Opts.Global.[Class VOIs] = {1, 1, 1, 1, 1, 1, 1, 1}
		Opts.Global.[VDF DLL] = "bpr.vdf"
		Opts.Global.[VDF Defaults] = {, , 0.15, 4, 0}


		ret_value_mma = RunMacro("TCB Run Procedure", "MMA", Opts, &Ret)

		//Open Link Flow Table and join it to the link layer table
		if base = 2010 then do
			FlowView  = OpenTable("Flow View", "FFB", {out_path + "\\Base_Year_2010\\MMA_LinkFlow.bin"})
			by_net_handle = ReadNetwork(input_dir + "2010modelnet.net")
			end
		else do
			FlowView  = OpenTable("Flow View", "FFB", {out_path + "\\Base_Year_Update_2022\\MMA_LinkFlow.bin"})
			by_net_handle = ReadNetwork(input_dir + "2020modelnet.net")
			end

		FinalView = JoinViews("Final View", link_layer_info[11] + "." + "ID", FlowView + "." + "ID1",)
		SelectFromNetwork("BY Links", "Several", by_net_handle, {{"Include", "All"}})
		
		//Clear the fill-able fields in the line layer
		Opts = null
		Opts.Input.[Dataview Set] = {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], }
		if base = 2010 then do
			Opts.Global.Fields = {"Tot_Flow2010","AB_Flow2010","BA_Flow2010"}
			end
		else do
			Opts.Global.Fields = {"Tot_Flow2022","AB_Flow2022","BA_Flow2022"}
			end
		Opts.Global.Method = "Value"
		Opts.Global.Parameter = null
		ret_value_filldat1 = RunMacro("TCB Run Operation", "Fill Dataview", Opts)
		
		//Fill the flow fields in the link layer
		Opts = null
		Opts.Input.[Dataview Set] = {{link_layer_info[10] + "|" + link_layer_info[11], "Flow View", {"ID"}, {"ID1"}}, "Final View"}
		if base = 2010 then do
			Opts.Global.Fields = {link_layer_info[11] + ".Tot_Flow2010", link_layer_info[11] + ".AB_Flow2010", link_layer_info[11] + ".BA_Flow2010"}
			end
		else do
			Opts.Global.Fields = {link_layer_info[11] + ".Tot_Flow2022", link_layer_info[11] + ".AB_Flow2022", link_layer_info[11] + ".BA_Flow2022"}
			end
		Opts.Global.Method = "Formula"
		Opts.Global.Parameter = {"[Flow View].Tot_Flow", "[Flow View].AB_Flow", "[Flow View].BA_Flow"}
		ret_value_filldat5 = RunMacro("TCB Run Operation", "Fill Dataview", Opts, &Ret)

		//Calculate the squared errors (SEs) and RMSPEs

		//Create RMSPE Selection Sets, limited to those links that have a traffic count, and whose flow is greater than flowmin
		
		//INPUT - set flowmin to limit the number of links used in the RMSPE calculation (0 is ideal)
		flowmin = 1000
		flowmin_str = R2S(flowmin)

		if base = 2010 then do
			AADT_ref_AB = "[2010_AB_AADT]"
			AADT_ref_BA = "[2010_BA_AADT]"
			Flow_ref_AB = "].AB_Flow2010 > "
			Flow_ref_BA = "].BA_Flow2010 > "
			Flow_ref_Tot = "Tot_Flow2010"
			Flow_ref_AB2 = "AB_Flow2010"
			Flow_ref_BA2 = "BA_Flow2010"
			end
		else do
			AADT_ref_AB = "[2022_AB_AADT]"
			AADT_ref_BA = "[2022_BA_AADT]"
			Flow_ref_AB = "].AB_Flow2022 > "
			Flow_ref_BA = "].BA_Flow2022 > "
			Flow_ref_Tot = "Tot_Flow2022"
			Flow_ref_AB2 = "AB_Flow2022"
			Flow_ref_BA2 = "BA_Flow2022"
			end

		//Selection sets for the Full set of links
		qryboth_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and" + AADT_ref_AB + "<> null and" + AADT_ref_BA + "<> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("Both RMSPE Set", "Several", qryboth_RMSPE)
		qryABonly_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and" + AADT_ref_AB + "<> null and" + AADT_ref_BA + "= null and [" + link_layer_info[11] + Flow_ref_AB + flowmin_str
		SelectByQuery("AB Only RMSPE Set", "Several", qryABonly_RMSPE)
		qryBAonly_RMSPE = "Select * where ValidforRMSPE = 1 and [Int_Ext Link] <> 1 and" + AADT_ref_AB + "= null and" + AADT_ref_BA + "<> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("BA Only RMSPE Set", "Several", qryBAonly_RMSPE)

		//Selection sets for AOT Functional Class 1
		qryboth_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("Both 1 RMSPE Set", "Several", qryboth_RMSPE_1)
		qryABonly_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " <> null and [2010_BA_AADT] = null and [" + link_layer_info[11] + Flow_ref_AB + flowmin_str
		SelectByQuery("AB Only 1 RMSPE Set", "Several", qryABonly_RMSPE_1)
		qryBAonly_RMSPE_1 = "Select * where [AOT_Func_Class] = 1 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " = null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("BA Only 1 RMSPE Set", "Several", qryBAonly_RMSPE_1)

		//Selection sets for AOT Functional Class 2
		qryboth_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("Both 2 RMSPE Set", "Several", qryboth_RMSPE_2)
		qryABonly_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " <> null and [2010_BA_AADT] = null and [" + link_layer_info[11] + Flow_ref_AB + flowmin_str
		SelectByQuery("AB Only 2 RMSPE Set", "Several", qryABonly_RMSPE_2)
		qryBAonly_RMSPE_2 = "Select * where [AOT_Func_Class] = 2 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " = null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("BA Only 2 RMSPE Set", "Several", qryBAonly_RMSPE_2)

		//Selection sets for AOT Functional Class 3
		qryboth_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("Both 3 RMSPE Set", "Several", qryboth_RMSPE_3)
		qryABonly_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " <> null and [2010_BA_AADT] = null and [" + link_layer_info[11] + Flow_ref_AB + flowmin_str
		SelectByQuery("AB Only 3 RMSPE Set", "Several", qryABonly_RMSPE_3)
		qryBAonly_RMSPE_3 = "Select * where [AOT_Func_Class] = 3 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " = null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("BA Only 3 RMSPE Set", "Several", qryBAonly_RMSPE_3)

		//Selection sets for AOT Functional Class 30
		qryboth_RMSPE_30 = "Select * where [AOT_Func_Class] > 29 and [AOT_Func_Class] < 40 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("Both 30 RMSPE Set", "Several", qryboth_RMSPE_30)

		//Selection sets for AOT Functional Class 40
		qryboth_RMSPE_40 = "Select * where [AOT_Func_Class] > 39 and [AOT_Func_Class] < 50 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("Both 40 RMSPE Set", "Several", qryboth_RMSPE_40)

		//Selection sets for AOT Functional Class 50+
		qryboth_RMSPE_50 = "Select * where [AOT_Func_Class] > 49 and [Int_Ext Link] <> 1 and ValidforRMSPE = 1 and " + AADT_ref_AB + " <> null and [2010_BA_AADT] <> null and [" + link_layer_info[11] + Flow_ref_BA + flowmin_str
		SelectByQuery("Both 50 RMSPE Set", "Several", qryboth_RMSPE_50)

		n_both = GetSetCount("Both RMSPE Set")
		n_AB_only = GetSetCount("AB Only RMSPE Set")
		n_BA_only = GetSetCount("BA Only RMSPE Set")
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
		Both_AADT_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		Both_AADT_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)
		ABonly_AADT_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		BAonly_AADT_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)

		//Get vectors for flow fields for the Full set
		Both_Flow_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		Both_Flow_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)
		ABonly_Flow_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		BAonly_Flow_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 1
		Both_AADT_vecAB_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		Both_AADT_vecBA_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)
		ABonly_AADT_vec_1 = GetDataVector(link_layer_info[11] + "|AB Only 1 RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		BAonly_AADT_vec_1 = GetDataVector(link_layer_info[11] + "|BA Only 1 RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)

		//Get vectors for both flow fields for Internal links with AOT Functiona Class = 1
		Both_Flow_vecAB_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		Both_Flow_vecBA_1 = GetDataVector(link_layer_info[11] + "|Both 1 RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)
		ABonly_Flow_vec_1 = GetDataVector(link_layer_info[11] + "|AB Only 1 RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		BAonly_Flow_vec_1 = GetDataVector(link_layer_info[11] + "|BA Only 1 RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 2
		Both_AADT_vecAB_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		Both_AADT_vecBA_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)
		ABonly_AADT_vec_2 = GetDataVector(link_layer_info[11] + "|AB Only 2 RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		BAonly_AADT_vec_2 = GetDataVector(link_layer_info[11] + "|BA Only 2 RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 2
		Both_Flow_vecAB_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		Both_Flow_vecBA_2 = GetDataVector(link_layer_info[11] + "|Both 2 RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)
		ABonly_Flow_vec_2 = GetDataVector(link_layer_info[11] + "|AB Only 2 RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		BAonly_Flow_vec_2 = GetDataVector(link_layer_info[11] + "|BA Only 2 RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 3
		Both_AADT_vecAB_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		Both_AADT_vecBA_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)
		ABonly_AADT_vec_3 = GetDataVector(link_layer_info[11] + "|AB Only 3 RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		BAonly_AADT_vec_3 = GetDataVector(link_layer_info[11] + "|BA Only 3 RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 3
		Both_Flow_vecAB_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		Both_Flow_vecBA_3 = GetDataVector(link_layer_info[11] + "|Both 3 RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)
		ABonly_Flow_vec_3 = GetDataVector(link_layer_info[11] + "|AB Only 3 RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		BAonly_Flow_vec_3 = GetDataVector(link_layer_info[11] + "|BA Only 3 RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 30
		Both_AADT_vecAB_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		Both_AADT_vecBA_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 30
		Both_Flow_vecAB_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		Both_Flow_vecBA_30 = GetDataVector(link_layer_info[11] + "|Both 30 RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 40
		Both_AADT_vecAB_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		Both_AADT_vecBA_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 40
		Both_Flow_vecAB_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		Both_Flow_vecBA_40 = GetDataVector(link_layer_info[11] + "|Both 40 RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)

		//Get vectors for AADT fields for Internal links with AOT Functional Class = 50+
		Both_AADT_vecAB_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links]." + AADT_ref_AB,)
		Both_AADT_vecBA_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links]." + AADT_ref_BA,)

		//Get vectors for both flow fields for Internal links with AOT Functional Class = 50+
		Both_Flow_vecAB_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links]." + Flow_ref_AB2,)
		Both_Flow_vecBA_50 = GetDataVector(link_layer_info[11] + "|Both 50 RMSPE Set", "[VT Region Links]." + Flow_ref_BA2,)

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
		if base = 2010 then do
			SE_out = CreateTable("SE Output", out_path + "\\Base_Year_2010\\SE_Out.bin", "FFB", {{"ID", "Integer",8, null,"No"}, {"AB SE", "Real", 16, 0, "No"}, {"BA SE", "Real", 16, 0, "No"}})
			end
		else do
			SE_out = CreateTable("SE Output", out_path + "\\Base_Year_Update_2022\\SE_Out.bin", "FFB", {{"ID", "Integer",8, null,"No"}, {"AB SE", "Real", 16, 0, "No"}, {"BA SE", "Real", 16, 0, "No"}})
			end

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
		Both_Flow_vecABsum = VectorStatistic(Both_Flow_vecAB, "Sum", {"True",, })
		Both_Flow_vecBAsum = VectorStatistic(Both_Flow_vecBA, "Sum", {"True",, })
		Both_AADT_vecABsum = VectorStatistic(Both_AADT_vecAB, "Sum", {"True",, })
		Both_AADT_vecBAsum = VectorStatistic(Both_AADT_vecBA, "Sum", {"True",, })

		Total_SE = Both_SE_vecABsum + Both_SE_vecBAsum
		Total_Flow = Both_Flow_vecABsum + Both_Flow_vecBAsum
		Total_Count = n_both
		Total_AADT = Both_AADT_vecABsum + Both_AADT_vecBAsum

		RMSPE_full = (pow((Total_SE)/(Total_Count),.5))/((Total_Flow)/(Total_Count))

		//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 1
		Both_SE_vecABsum_1 = VectorStatistic(Both_SE_vecAB_1, "Sum", {"True",, })
		Both_SE_vecBAsum_1 = VectorStatistic(Both_SE_vecBA_1, "Sum", {"True",, }) 
		Both_Flow_vecABsum_1 = VectorStatistic(Both_Flow_vecAB_1, "Sum", {"True",, })
		Both_Flow_vecBAsum_1 = VectorStatistic(Both_Flow_vecBA_1, "Sum", {"True",, })
		Both_AADT_vecABsum_1 = VectorStatistic(Both_AADT_vecAB_1, "Sum", {"True",, })
		Both_AADT_vecBAsum_1 = VectorStatistic(Both_AADT_vecBA_1, "Sum", {"True",, })

		Total_SE_1 = Both_SE_vecABsum_1 + Both_SE_vecBAsum_1
		Total_Flow_1 = Both_Flow_vecABsum_1 + Both_Flow_vecBAsum_1
		Total_Count_1 = n_both_1
		Total_AADT_1 = Both_AADT_vecABsum_1 + Both_AADT_vecBAsum_1

		RMSPE_1 = (pow((Total_SE_1)/(Total_Count_1),.5))/((Total_Flow_1)/(Total_Count_1))

		//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 2
		Both_SE_vecABsum_2 = VectorStatistic(Both_SE_vecAB_2, "Sum", {"True",, })
		Both_SE_vecBAsum_2 = VectorStatistic(Both_SE_vecBA_2, "Sum", {"True",, }) 
		Both_Flow_vecABsum_2 = VectorStatistic(Both_Flow_vecAB_2, "Sum", {"True",, })
		Both_Flow_vecBAsum_2 = VectorStatistic(Both_Flow_vecBA_2, "Sum", {"True",, })
		Both_AADT_vecABsum_2 = VectorStatistic(Both_AADT_vecAB_2, "Sum", {"True",, })
		Both_AADT_vecBAsum_2 = VectorStatistic(Both_AADT_vecBA_2, "Sum", {"True",, })

		Total_AADT_2 = Both_AADT_vecABsum_2 + Both_AADT_vecBAsum_2

		Total_SE_2 = Both_SE_vecABsum_2 + Both_SE_vecBAsum_2
		Total_Flow_2 = Both_Flow_vecABsum_2 + Both_Flow_vecBAsum_2
		Total_Count_2 = n_both_2

		RMSPE_2 = (pow((Total_SE_2)/(Total_Count_2),.5))/((Total_Flow_2)/(Total_Count_2))

		//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 3
		Both_SE_vecABsum_3 = VectorStatistic(Both_SE_vecAB_3, "Sum", {"True",, })
		Both_SE_vecBAsum_3 = VectorStatistic(Both_SE_vecBA_3, "Sum", {"True",, }) 
		Both_Flow_vecABsum_3 = VectorStatistic(Both_Flow_vecAB_3, "Sum", {"True",, })
		Both_Flow_vecBAsum_3 = VectorStatistic(Both_Flow_vecBA_3, "Sum", {"True",, })
		Both_AADT_vecABsum_3 = VectorStatistic(Both_AADT_vecAB_3, "Sum", {"True",, })
		Both_AADT_vecBAsum_3 = VectorStatistic(Both_AADT_vecBA_3, "Sum", {"True",, })

		Total_AADT_3 = Both_AADT_vecABsum_3 + Both_AADT_vecBAsum_3

		Total_SE_3 = Both_SE_vecABsum_3 + Both_SE_vecBAsum_3
		Total_Flow_3 = Both_Flow_vecABsum_3 + Both_Flow_vecBAsum_3
		Total_Count_3 = n_both_3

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
		if n_both_50 > 0 then do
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
			end
		else do
			RMSPE_50 = 0
			end

		if base = 2010 then do
			RMSPE_out = CreateTable("RMSPE Outputs", out_path + "\\Base_Year_2010\\RMSPE_Outputs.bin", "FFB", {{"Set", "String", 20, null, "No"}, {"Count", "Integer", 8, null, "No"}, {"Sum of SEs", "Real", 16, 0, "No"}, {"Sum of Flows", "Real", 16, 0, "No"}, {"Sum of AADTs", "Real", 16, 0, "No"}, {"RMSPE", "Real", 8, 3, "No"}})
			end
		else do
			RMSPE_out = CreateTable("RMSPE Outputs", out_path + "\\Base_Year_Update_2022\\RMSPE_Outputs.bin", "FFB", {{"Set", "String", 20, null, "No"}, {"Count", "Integer", 8, null, "No"}, {"Sum of SEs", "Real", 16, 0, "No"}, {"Sum of Flows", "Real", 16, 0, "No"}, {"Sum of AADTs", "Real", 16, 0, "No"}, {"RMSPE", "Real", 8, 3, "No"}})
			end

		full_rh = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Full", Total_Count, Total_SE, Total_Flow, Total_AADT, RMSPE_full}}, )
		ie_rh = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Int_Ext", Total_Count_IE, Total_SE_IE, Total_Flow_IE, Total_AADT_IE, RMSPE_IE}}, )
		rh_1 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 1", Total_Count_1, Total_SE_1, Total_Flow_1, Total_AADT_1, RMSPE_1}}, )
		rh_2 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 2", Total_Count_2, Total_SE_2, Total_Flow_2, Total_AADT_2, RMSPE_2}}, )
		rh_3 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 3", Total_Count_3, Total_SE_3, Total_Flow_3, Total_AADT_3, RMSPE_3}}, )
		rh_30 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 30", Total_Count_30, Total_SE_30, Total_Flow_30, Total_AADT_30, RMSPE_30}}, )
		rh_40 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 40", Total_Count_40, Total_SE_40, Total_Flow_40, Total_AADT_40, RMSPE_40}}, )
		rh_50 = AddRecords(RMSPE_out, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 50+", Total_Count_50, Total_SE_50, Total_Flow_50, Total_AADT_50, RMSPE_50}}, )

		////VMT Output Tables
		//The first table will be for VMT that occurred in towns
		SetView("Final View")
		qry_VMT_VT = "Select * where Centroid_Connector <> 1 and " + Flow_ref_Tot + " > 0 and [Vermont?] = 1"
		n_vt_out = SelectByQuery("VT Output Set", "Several", qry_VMT_VT)

		vmt_output_vecs_by_link = GetDataVectors("Final View|VT Output Set", {"[Town or City]","Length", "AB_Flow_TRUCK_VTs", "BA_Flow_TRUCK_VTs", "AB_Flow_PassCar_VTs_A", "BA_Flow_PassCar_VTs_A", "AB_Flow_PassCar_VTs_B","BA_Flow_PassCar_VTs_B", "AB_Flow_PassCar_VTs_C", "BA_Flow_PassCar_VTs_C", "AB_Flow_PassCar_VTs_D", "BA_Flow_PassCar_VTs_D", "AB_Flow_PassCar_VTs_E", "BA_Flow_PassCar_VTs_E", "AB_Flow_PassCar_VTs_F", "BA_Flow_PassCar_VTs_F", "AB_Flow_PassCar_VTs_G", "BA_Flow_PassCar_VTs_G"}, {{"Column Based", "True"}, {"Missing as Zero", "True"}, {"Sort Order", {{"[Town or City]", "Ascending"}}}})

		unique_towns = SortVector(vmt_output_vecs_by_link[1],{{"Unique","True"}})
		town_length = unique_towns.length

		agg_Truck_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
		agg_PassCar_A_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
		agg_PassCar_B_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
		agg_PassCar_C_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
		agg_PassCar_D_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
		agg_PassCar_E_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
		agg_PassCar_F_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
		agg_PassCar_G_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
		
		for s = 1 to town_length do
			for t = 1 to n_vt_out do
				if vmt_output_vecs_by_link[1][t] = unique_towns[s] then do
					agg_Truck_VMTs[s] = agg_Truck_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[3][t] + vmt_output_vecs_by_link[4][t])
					agg_PassCar_A_VMTs[s] = agg_PassCar_A_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[5][t] + vmt_output_vecs_by_link[6][t])
					agg_PassCar_B_VMTs[s] = agg_PassCar_B_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[7][t] + vmt_output_vecs_by_link[8][t])
					agg_PassCar_C_VMTs[s] = agg_PassCar_C_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[9][t] + vmt_output_vecs_by_link[10][t])
					agg_PassCar_D_VMTs[s] = agg_PassCar_D_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[11][t] + vmt_output_vecs_by_link[12][t])
					agg_PassCar_E_VMTs[s] = agg_PassCar_E_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[13][t] + vmt_output_vecs_by_link[14][t])
					agg_PassCar_F_VMTs[s] = agg_PassCar_F_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[15][t] + vmt_output_vecs_by_link[16][t])
					agg_PassCar_G_VMTs[s] = agg_PassCar_G_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[17][t] + vmt_output_vecs_by_link[18][t])
					end
				end
			end

		//Open the Vehicle Class MPGe Table and read its fields into vectors
		veh_class_mpg_table = input_dir + "\\MPGeCombinedbyClass_AllYears.bin"
		veh_class_mpg_vw = OpenTable("Veh_Class_MPGs", "FFB", {veh_class_mpg_table},)
		veh_class_mpg_fields = GetTableStructure(veh_class_mpg_vw)
		veh_class_mpgs = GetDataVectors(veh_class_mpg_vw + "|", {veh_class_mpg_fields[2][1],veh_class_mpg_fields[3][1],veh_class_mpg_fields[4][1],veh_class_mpg_fields[5][1],veh_class_mpg_fields[6][1],veh_class_mpg_fields[7][1]},)

		//Calculate fuel used (only for classes A thru F)
		if base = 2010 then do
			Fuel_Used = agg_Truck_VMTs/veh_class_mpgs[3][1] + agg_PassCar_A_VMTs/veh_class_mpgs[3][2] + agg_PassCar_B_VMTs/veh_class_mpgs[3][3] + agg_PassCar_C_VMTs/veh_class_mpgs[3][4] + agg_PassCar_D_VMTs/veh_class_mpgs[3][5] + agg_PassCar_E_VMTs/veh_class_mpgs[3][6] + agg_PassCar_F_VMTs/veh_class_mpgs[3][7]
			end
		else do
			Fuel_Used = agg_Truck_VMTs/veh_class_mpgs[5][1] + agg_PassCar_A_VMTs/veh_class_mpgs[5][2] + agg_PassCar_B_VMTs/veh_class_mpgs[5][3] + agg_PassCar_C_VMTs/veh_class_mpgs[5][4] + agg_PassCar_D_VMTs/veh_class_mpgs[5][5] + agg_PassCar_E_VMTs/veh_class_mpgs[5][6] + agg_PassCar_F_VMTs/veh_class_mpgs[5][7]
			end

		//Open the Vehicle Class Emissions Table and read its fields into vectors
		veh_class_co2_table = input_dir + "\\CO2EmissionsbyClass_AllYears.bin"
		veh_class_co2_vw = OpenTable("Veh_Class_CO2", "FFB", {veh_class_co2_table},)
		veh_class_co2_fields = GetTableStructure(veh_class_co2_vw)
		veh_class_co2 = GetDataVectors(veh_class_co2_vw + "|", {veh_class_co2_fields[2][1],veh_class_co2_fields[3][1],veh_class_co2_fields[4][1],veh_class_co2_fields[5][1]},)

		//Calculate carbon emitted (only for classes A thru F)
		if base = 2010 then do
			Tons_Carbon = (agg_Truck_VMTs*veh_class_co2[1][1] + agg_PassCar_A_VMTs*veh_class_co2[1][2] + agg_PassCar_B_VMTs*veh_class_co2[1][3] + agg_PassCar_C_VMTs*veh_class_co2[1][4] + agg_PassCar_D_VMTs*veh_class_co2[1][5] + agg_PassCar_E_VMTs*veh_class_co2[1][6] + agg_PassCar_F_VMTs*veh_class_co2[1][7])/1000000
			end
		else do
			Tons_Carbon = (agg_Truck_VMTs*veh_class_co2[3][1] + agg_PassCar_A_VMTs*veh_class_co2[3][2] + agg_PassCar_B_VMTs*veh_class_co2[3][3] + agg_PassCar_C_VMTs*veh_class_co2[3][4] + agg_PassCar_D_VMTs*veh_class_co2[3][5] + agg_PassCar_E_VMTs*veh_class_co2[3][6] + agg_PassCar_F_VMTs*veh_class_co2[3][7])/1000000
			end

		statewide_vmt = VectorStatistic(agg_Truck_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_A_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_B_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_C_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_D_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_E_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_F_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_G_VMTs, "Sum", )
		total_fuel_used = VectorStatistic(Fuel_Used, "Sum", )
		total_carbon_emissions = VectorStatistic(Tons_Carbon, "Sum", )

		//Create and populate the VMT Outputs table
		if base = 2010 then do
			VMT_out = CreateTable("VMT in Towns", out_path + "\\Base_Year_2010\\VMTinTowns.bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"}, {"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"}, {"VMT_Class_C", "Real", 16, 0, "No"}, {"VMT_Class_D", "Real", 16, 0, "No"}, {"VMT_Class_E", "Real", 16, 0, "No"}, {"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			end
		else do
			VMT_out = CreateTable("VMT in Towns", out_path + "\\Base_Year_Update_2022\\VMTinTowns.bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"}, {"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"}, {"VMT_Class_C", "Real", 16, 0, "No"}, {"VMT_Class_D", "Real", 16, 0, "No"}, {"VMT_Class_E", "Real", 16, 0, "No"}, {"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			end

		AddRecords("VMT in Towns", , , {{"Empty Records", town_length}})
		SetDataVectors("VMT in Towns|", {{"Town", unique_towns}, {"VMT_Truck", agg_Truck_VMTs}, {"VMT_Class_A", agg_PassCar_A_VMTs}, {"VMT_Class_B", agg_PassCar_B_VMTs}, {"VMT_Class_C", agg_PassCar_C_VMTs}, {"VMT_Class_D", agg_PassCar_D_VMTs}, {"VMT_Class_E", agg_PassCar_E_VMTs}, {"VMT_Class_F", agg_PassCar_F_VMTs}, {"VMT_Class_G", agg_PassCar_G_VMTs}, {"Ge Fuel Used (gal)", Fuel_Used}, {"Carbon Emissions (mT)", Tons_Carbon}}, )
		AddRecord("VMT in Towns", {{"Town", "All"}, {"VMT_Truck", VectorStatistic(agg_Truck_VMTs, "Sum", )}, {"VMT_Class_A", VectorStatistic(agg_PassCar_A_VMTs, "Sum", )}, {"VMT_Class_B", VectorStatistic(agg_PassCar_B_VMTs, "Sum", )}, {"VMT_Class_C", VectorStatistic(agg_PassCar_C_VMTs, "Sum", )}, {"VMT_Class_D",VectorStatistic(agg_PassCar_D_VMTs, "Sum", )}, {"VMT_Class_E", VectorStatistic(agg_PassCar_E_VMTs, "Sum", )}, {"VMT_Class_F", VectorStatistic(agg_PassCar_F_VMTs, "Sum", )}, {"VMT_Class_G", VectorStatistic(agg_PassCar_G_VMTs, "Sum", )}, {"Ge Fuel Used (gal)", total_fuel_used}, {"Carbon Emissions (mT)", total_carbon_emissions}})

		//The second table is for VMT that occurred by origin town
		//Calculate shortest paths in miles
		Opts = null
		if base = 2010 then do
			Opts.Input.Network = input_dir + "2010modelnet.net"
			Opts.Output.[Output Matrix].[File Name] = out_path + "\\Base_Year_2010\\SPMAT-Length.mtx"
			end
		else do
			Opts.Input.Network = input_dir + "2020modelnet.net"
			Opts.Output.[Output Matrix].[File Name] = out_path + "\\Base_Year_Update_2022\\SPMAT-Length.mtx"
			end
		Opts.Input.[Origin Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Origin Set", "Select * where Centroid = 1"}
		Opts.Input.[Destination Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Destination Set", "Select * where Centroid = 1"}
		Opts.Input.[Via Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes"}
		Opts.Field.Minimize = "Length"
		Opts.Field.Nodes = "[VT Region Nodes].ID"
		Opts.Flag = {}
		Opts.Output.[Output Matrix].Label = "Shortest Path"
		Opts.Output.[Output Matrix].Compression = 1
		ret_value_spmat = RunMacro("TCB Run Procedure", "TCSPMAT", Opts, &Ret)

		//Make a new index back to the TAZ IDs
		if base = 2010 then do
			sp_length_mat_path = out_path + "\\Base_Year_2010\\SPMAT-Length.mtx"
			end
		else do
			sp_length_mat_path = out_path + "\\Base_Year_Update_2022\\SPMAT-Length.mtx"
			end
		Opts = null
		Opts.Input.[Current Matrix] = sp_length_mat_path
		Opts.Input.[Index Type] = "Both"
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "TAZ IDs"
		ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		//New index back to Towns
		Opts = null
		Opts.Input.[Current Matrix] = sp_length_mat_path
		Opts.Input.[Index Type] = "Both"
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "Town"}
		Opts.Output.[New Index] = "Town IDs"
		ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

		//Make new cores in it for the VMT
		Opts = null
		Opts.Input.[Input Matrix] = sp_length_mat_path
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VMT_A"
		ret_value_nc10 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VMT_B"
		ret_value_nc11 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VMT_C"
		ret_value_nc12 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VMT_D"
		ret_value_nc13 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VMT_E"
		ret_value_nc14 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VMT_F"
		ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VMT_G"
		ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)	
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "TRUCK_VMT"
		ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)	

		//Get currencies on the new SP length matrix and the trip matrix
        sp_length_taz_mc1 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "Length", "TAZ IDs", "TAZ IDs")
        sp_length_taz_mc2 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_A", "TAZ IDs", "TAZ IDs")
        sp_length_taz_mc3 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_B", "TAZ IDs", "TAZ IDs")
        sp_length_taz_mc4 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_C", "TAZ IDs", "TAZ IDs")
        sp_length_taz_mc5 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_D", "TAZ IDs", "TAZ IDs")
        sp_length_taz_mc6 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_E", "TAZ IDs", "TAZ IDs")
        sp_length_taz_mc7 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_F", "TAZ IDs", "TAZ IDs")
        sp_length_taz_mc8 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_G", "TAZ IDs", "TAZ IDs")
        sp_length_taz_mc9 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "TRUCK_VMT", "TAZ IDs", "TAZ IDs")
		tazid_mc_array = CreateMatrixCurrencies(gravity_out, "TAZ IDs", "TAZ IDs",)

		//Multiply the SP matrix by the vehicle trip matrices
		sp_length_taz_mc2 := tazid_mc_array.[PassCar_VTs_A]*sp_length_taz_mc1
		sp_length_taz_mc3 := tazid_mc_array.[PassCar_VTs_B]*sp_length_taz_mc1
		sp_length_taz_mc4 := tazid_mc_array.[PassCar_VTs_C]*sp_length_taz_mc1
		sp_length_taz_mc5 := tazid_mc_array.[PassCar_VTs_D]*sp_length_taz_mc1
		sp_length_taz_mc6 := tazid_mc_array.[PassCar_VTs_E]*sp_length_taz_mc1
		sp_length_taz_mc7 := tazid_mc_array.[PassCar_VTs_F]*sp_length_taz_mc1
		sp_length_taz_mc8 := tazid_mc_array.[PassCar_VTs_G]*sp_length_taz_mc1
		sp_length_taz_mc9 := tazid_mc_array.[TRUCK_VTs]*sp_length_taz_mc1

        Opts = null
        Opts.Input.[Matrix Currency] = {sp_length_mat_path, "PassCar_VMT_G", "Origin", "Destination"}
        Opts.Input.[Aggregation View] = {new_path + "\\GIS Files\\Model_ARN2.DBD|VT Region Nodes", "VT Region Nodes"}
        Opts.Global.[Row Names] = {"[VT Region Nodes].ID", "[VT Region Nodes].Town"}
        Opts.Global.[Column Names] = {"[VT Region Nodes].ID", "[VT Region Nodes].Town"}
        Opts.Global.Cores = {"PassCar_VMT_A", "PassCar_VMT_B", "PassCar_VMT_C", "PassCar_VMT_D", "PassCar_VMT_E", "PassCar_VMT_F", "PassCar_VMT_G", "TRUCK_VMT"}
        Opts.Output.[Aggregated Matrix].Label = "Aggregated Matrix"
        Opts.Output.[Aggregated Matrix].Type = "float"
        Opts.Output.[Aggregated Matrix].Compression = 1
		if base = 2010 then do
			agg_path = out_path + "\\Base_Year_2010\\AggregatedbyTown.MTX"
			end
		else do
			agg_path = out_path + "\\Base_Year_Update_2022\\AggregatedbyTown.MTX"
			end
		Opts.Output.[Aggregated Matrix].[File Name] = agg_path
        Opts.Output.[Aggregated Matrix].Aggregation = "Sum"
        Opts.Output.[Aggregated Matrix].Cores = {"PassCar_VMT_A", "PassCar_VMT_B", "PassCar_VMT_C", "PassCar_VMT_D", "PassCar_VMT_E", "PassCar_VMT_F", "PassCar_VMT_G", "TRUCK_VMT"}

        ret_ok = RunMacro("TCB Run Operation", "Aggregate Matrix", Opts, &Ret)

        //Open the aggregated matrix and get its currencies
        sp_length_town_mc1 = RunMacro("TCB Create Matrix Currency", agg_path, "Sum of PassCar_VMT_A", "Row_Town", "Col_Town")
        sp_length_town_mc2 = RunMacro("TCB Create Matrix Currency", agg_path, "Sum of PassCar_VMT_B", "Row_Town", "Col_Town")
        sp_length_town_mc3 = RunMacro("TCB Create Matrix Currency", agg_path, "Sum of PassCar_VMT_C", "Row_Town", "Col_Town")
        sp_length_town_mc4 = RunMacro("TCB Create Matrix Currency", agg_path, "Sum of PassCar_VMT_D", "Row_Town", "Col_Town")
        sp_length_town_mc5 = RunMacro("TCB Create Matrix Currency", agg_path, "Sum of PassCar_VMT_E", "Row_Town", "Col_Town")
        sp_length_town_mc6 = RunMacro("TCB Create Matrix Currency", agg_path, "Sum of PassCar_VMT_F", "Row_Town", "Col_Town")
        sp_length_town_mc7 = RunMacro("TCB Create Matrix Currency", agg_path, "Sum of PassCar_VMT_G", "Row_Town", "Col_Town")
        sp_length_town_mc8 = RunMacro("TCB Create Matrix Currency", agg_path, "Sum of TRUCK_VMT", "Row_Town", "Col_Town")

		//Sum the town-origin VMT matrices by row to get array of sums by town
		town_origin_VMT_A = GetMatrixMarginals(sp_length_town_mc1, "Sum", "row")
		town_origin_VMT_B = GetMatrixMarginals(sp_length_town_mc2, "Sum", "row")
		town_origin_VMT_C = GetMatrixMarginals(sp_length_town_mc3, "Sum", "row")
		town_origin_VMT_D = GetMatrixMarginals(sp_length_town_mc4, "Sum", "row")
		town_origin_VMT_E = GetMatrixMarginals(sp_length_town_mc5, "Sum", "row")
		town_origin_VMT_F = GetMatrixMarginals(sp_length_town_mc6, "Sum", "row")
		town_origin_VMT_G = GetMatrixMarginals(sp_length_town_mc7, "Sum", "row")
		town_origin_VMT_Truck = GetMatrixMarginals(sp_length_town_mc8, "Sum", "row")
        m = OpenMatrix(agg_path, )
        town_origin_IDs = GetMatrixIndexIDs(m, "Row_Town")

		vmt_tabl_length = town_origin_VMT_Truck.length

		//Get origin town names
		taz_layer_info = GetLayerInfo("Vermont TAZs")
		taz_viewfs = GetFields(taz_layer_info[11], "All")
		taz_view_vecs = GetDataVectors(taz_layer_info[11] + "|", taz_viewfs[1], )
		taz_view_length = taz_view_vecs[1].length

		//Loop through the town codes and names to fill a new array with names
		dim town_origin_names[vmt_tabl_length]
		dim curr_codes[taz_view_length]
		dim curr_names[taz_view_length]
		curr_codes = V2A(taz_view_vecs[6])
		curr_names = V2A(taz_view_vecs[7])

		for z = 1 to vmt_tabl_length do
			for q = 1 to taz_view_length do
				if curr_codes[q] = town_origin_IDs[z] then do
					town_origin_names[z] = curr_names[q]
					end
				end
			end

		//Make a table of origin towns, VMT by vehicle class, gasoline used, and carbon emitted, and fill it with the arrays above
        dim Fuel_Used_to[vmt_tabl_length]
        dim Tons_Carbon_to[vmt_tabl_length]

		//Calculate fuel used (only for classes A thru F)
        for x = 1 to vmt_tabl_length do
			if base = 2010 then do
				Fuel_Used_to[x] = town_origin_VMT_Truck[x]/veh_class_mpgs[3][1] + town_origin_VMT_A[x]/veh_class_mpgs[3][2] + town_origin_VMT_B[x]/veh_class_mpgs[3][3] + town_origin_VMT_C[x]/veh_class_mpgs[3][4] + town_origin_VMT_D[x]/veh_class_mpgs[3][5] + town_origin_VMT_E[x]/veh_class_mpgs[3][6] + town_origin_VMT_F[x]/veh_class_mpgs[3][7]
				end
			else do
				Fuel_Used_to[x] = town_origin_VMT_Truck[x]/veh_class_mpgs[5][1] + town_origin_VMT_A[x]/veh_class_mpgs[5][2] + town_origin_VMT_B[x]/veh_class_mpgs[5][3] + town_origin_VMT_C[x]/veh_class_mpgs[5][4] + town_origin_VMT_D[x]/veh_class_mpgs[5][5] + town_origin_VMT_E[x]/veh_class_mpgs[5][6] + town_origin_VMT_F[x]/veh_class_mpgs[5][7]
				end
            end

		//Calculate carbon emitted (only for classes A thru F)
        for y = 1 to vmt_tabl_length do
			if base = 2010 then do
				Tons_Carbon_to[y] = (town_origin_VMT_Truck[y]*veh_class_co2[1][1] + town_origin_VMT_A[y]*veh_class_co2[1][2] + town_origin_VMT_B[y]*veh_class_co2[1][3] + town_origin_VMT_C[y]*veh_class_co2[1][4] + town_origin_VMT_D[y]*veh_class_co2[1][5] + town_origin_VMT_E[y]*veh_class_co2[1][6] + town_origin_VMT_F[y]*veh_class_co2[1][7])/1000000
				end
			else do
				Tons_Carbon_to[y] = (town_origin_VMT_Truck[y]*veh_class_co2[3][1] + town_origin_VMT_A[y]*veh_class_co2[3][2] + town_origin_VMT_B[y]*veh_class_co2[3][3] + town_origin_VMT_C[y]*veh_class_co2[3][4] + town_origin_VMT_D[y]*veh_class_co2[3][5] + town_origin_VMT_E[y]*veh_class_co2[3][6] + town_origin_VMT_F[y]*veh_class_co2[3][7])/1000000
				end
            end

		if base = 2010 then do
			VMT_to_out = CreateTable("VMT by Towns", out_path + "\\Base_Year_2010\\VMTbyTowns.bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"}, {"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"}, {"VMT_Class_C", "Real", 16, 0, "No"}, {"VMT_Class_D", "Real", 16, 0, "No"}, {"VMT_Class_E", "Real", 16, 0, "No"}, {"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			end
		else do
			VMT_to_out = CreateTable("VMT by Towns", out_path + "\\Base_Year_Update_2022\\VMTbyTowns.bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"}, {"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"}, {"VMT_Class_C", "Real", 16, 0, "No"}, {"VMT_Class_D", "Real", 16, 0, "No"}, {"VMT_Class_E", "Real", 16, 0, "No"}, {"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			end
		AddRecords("VMT by Towns", , , {{"Empty Records", vmt_tabl_length}})
		SetDataVectors("VMT by Towns|", {{"Town", A2V(town_origin_names)}, {"VMT_Truck", A2V(town_origin_VMT_Truck)}, {"VMT_Class_A", A2V(town_origin_VMT_A)}, {"VMT_Class_B", A2V(town_origin_VMT_B)}, {"VMT_Class_C", A2V(town_origin_VMT_C)}, {"VMT_Class_D", A2V(town_origin_VMT_D)}, {"VMT_Class_E", A2V(town_origin_VMT_E)}, {"VMT_Class_F", A2V(town_origin_VMT_F)}, {"VMT_Class_G", A2V(town_origin_VMT_G)}, {"Ge Fuel Used (gal)", A2V(Fuel_Used_to)}, {"Carbon Emissions (mT)", A2V(Tons_Carbon_to)}}, )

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
		fy_str = R2S(fy)
		
		if period = 5 then do 
			fy_outpath = out_path + "\\" + "Update_Year_2015"
			end
		else if period = 9 then do
			fy_outpath = out_path + "\\" + "Update_Year_2019"
			end 
		else do
			fy_outpath = out_path + "\\" + "Forecast_Year_" + fy_str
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
		gravity_out = OpenMatrix(fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", )
		nodeid_mc_array = CreateMatrixCurrencies(gravity_out, "Row ID's", "Col ID's", )

		//Get specs on the link layer for the assignment macro
		link_layer_info = GetLayerInfo("VT Region Links")
		link_path = SplitPath(link_layer_info[10])

		//Run the MMA assignment
		Opts = null
		Opts.Input.Database = link_layer_info[10]
		Opts.Input.Network = fynet
		Opts.Input.[OD Matrix Currency] = nodeid_mc_array.[HBW_SD]
		Opts.Input.[Exclusion Link Sets] = {{link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Trucks", "Select * where NoTrucks = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}}
		Opts.Field.[Turn Attributes] = { , , , , , , , }
		Opts.Field.[Class Names] = {"TRUCK_VTs", "PassCar_VTs_A", "PassCar_VTs_B", "PassCar_VTs_C", "PassCar_VTs_D", "PassCar_VTs_E", "PassCar_VTs_F", "PassCar_VTs_G"}
		Opts.Field.[Operating Cost Fields] = {"None", "None", "None", "None", "None", "None", "None", "None"}
		Opts.Field.[PCE Fields] = {"None", "None", "None", "None", "None", "None", "None", "None"}
		Opts.Field.[VDF Fld Names] = {"FF_Time", "Daily_Cap", "Alpha", "Beta", "None"}
		Opts.Global.[Load Method] = "UE"
		Opts.Global.[Loading Multiplier] = 1
		Opts.Global.Convergence = conv
		Opts.Global.Iterations = 500
		Opts.Global.[Number of Classes] = 8
		Opts.Global.[Class PCEs] = {1.5, 1, 1, 1, 1, 1, 1, 1}
		Opts.Global.[Class VOIs] = {1, 1, 1, 1, 1, 1, 1, 1}
		Opts.Global.[VDF DLL] = "bpr.vdf"
		Opts.Global.[VDF Defaults] = {, , 0.15, 4, 0}
		Opts.Output.[Flow Table] = fy_outpath + "\\MMA_LinkFlow" + fy_str + ".bin"
		Opts.Output.[Iteration Log] = fy_outpath + "\\MMA_IterationLog" + fy_str + ".bin"
		ret_value_mma_fy = RunMacro("TCB Run Procedure", "MMA", Opts, &Ret)

		if period = 5 then do
			
			//Open Link Flow Table and join it to the link layer table
			FlowViewFY  = OpenTable("FlowViewFY", "FFB", {fy_outpath + "\\MMA_LinkFlow" + fy_str + ".bin"}, )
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
			Both_Flow_vecABsum = VectorStatistic(Both_Flow_vecAB, "Sum", {"True",, })
			Both_Flow_vecBAsum = VectorStatistic(Both_Flow_vecBA, "Sum", {"True",, })
			Both_AADT_vecABsum = VectorStatistic(Both_AADT_vecAB, "Sum", {"True",, })
			Both_AADT_vecBAsum = VectorStatistic(Both_AADT_vecBA, "Sum", {"True",, })

			Total_SE = Both_SE_vecABsum + Both_SE_vecBAsum
			Total_Flow = Both_Flow_vecABsum + Both_Flow_vecBAsum
			Total_Count = n_both
			Total_AADT = Both_AADT_vecABsum + Both_AADT_vecBAsum

			RMSPE_full = (pow((Total_SE)/(Total_Count),.5))/((Total_Flow)/(Total_Count))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 1
			Both_SE_vecABsum_1 = VectorStatistic(Both_SE_vecAB_1, "Sum", {"True",, })
			Both_SE_vecBAsum_1 = VectorStatistic(Both_SE_vecBA_1, "Sum", {"True",, }) 
			Both_Flow_vecABsum_1 = VectorStatistic(Both_Flow_vecAB_1, "Sum", {"True",, })
			Both_Flow_vecBAsum_1 = VectorStatistic(Both_Flow_vecBA_1, "Sum", {"True",, })
			Both_AADT_vecABsum_1 = VectorStatistic(Both_AADT_vecAB_1, "Sum", {"True",, })
			Both_AADT_vecBAsum_1 = VectorStatistic(Both_AADT_vecBA_1, "Sum", {"True",, })

			Total_SE_1 = Both_SE_vecABsum_1 + Both_SE_vecBAsum_1
			Total_Flow_1 = Both_Flow_vecABsum_1 + Both_Flow_vecBAsum_1
			Total_Count_1 = n_both_1
			Total_AADT_1 = Both_AADT_vecABsum_1 + Both_AADT_vecBAsum_1

			RMSPE_1 = (pow((Total_SE_1)/(Total_Count_1),.5))/((Total_Flow_1)/(Total_Count_1))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 2
			Both_SE_vecABsum_2 = VectorStatistic(Both_SE_vecAB_2, "Sum", {"True",, })
			Both_SE_vecBAsum_2 = VectorStatistic(Both_SE_vecBA_2, "Sum", {"True",, }) 
			Both_Flow_vecABsum_2 = VectorStatistic(Both_Flow_vecAB_2, "Sum", {"True",, })
			Both_Flow_vecBAsum_2 = VectorStatistic(Both_Flow_vecBA_2, "Sum", {"True",, })
			Both_AADT_vecABsum_2 = VectorStatistic(Both_AADT_vecAB_2, "Sum", {"True",, })
			Both_AADT_vecBAsum_2 = VectorStatistic(Both_AADT_vecBA_2, "Sum", {"True",, })

			Total_AADT_2 = Both_AADT_vecABsum_2 + Both_AADT_vecBAsum_2

			Total_SE_2 = Both_SE_vecABsum_2 + Both_SE_vecBAsum_2
			Total_Flow_2 = Both_Flow_vecABsum_2 + Both_Flow_vecBAsum_2
			Total_Count_2 = n_both_2

			RMSPE_2 = (pow((Total_SE_2)/(Total_Count_2),.5))/((Total_Flow_2)/(Total_Count_2))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 3
			Both_SE_vecABsum_3 = VectorStatistic(Both_SE_vecAB_3, "Sum", {"True",, })
			Both_SE_vecBAsum_3 = VectorStatistic(Both_SE_vecBA_3, "Sum", {"True",, }) 
			Both_Flow_vecABsum_3 = VectorStatistic(Both_Flow_vecAB_3, "Sum", {"True",, })
			Both_Flow_vecBAsum_3 = VectorStatistic(Both_Flow_vecBA_3, "Sum", {"True",, })
			Both_AADT_vecABsum_3 = VectorStatistic(Both_AADT_vecAB_3, "Sum", {"True",, })
			Both_AADT_vecBAsum_3 = VectorStatistic(Both_AADT_vecBA_3, "Sum", {"True",, })

			Total_AADT_3 = Both_AADT_vecABsum_3 + Both_AADT_vecBAsum_3

			Total_SE_3 = Both_SE_vecABsum_3 + Both_SE_vecBAsum_3
			Total_Flow_3 = Both_Flow_vecABsum_3 + Both_Flow_vecBAsum_3
			Total_Count_3 = n_both_3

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
            if n_both_50 > 0 then do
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
                end
            else do
                RMSPE_50 = 0
                end

			RMSPE_out2015 = CreateTable("RMSPE Outputs", fy_outpath + "\\RMSPE_Outputs2015.bin", "FFB", {{"Set", "String", 20, null, "No"}, {"Count", "Integer", 12, null, "No"}, {"Sum of SEs", "Real", 16, 0, "No"}, {"Sum of Flows", "Real", 16, 0, "No"}, {"Sum of AADTs", "Real", 16, 0, "No"}, {"RMSPE", "Real", 12, 3, "No"}})

			full_rh = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Full", Total_Count, Total_SE, Total_Flow, Total_AADT, RMSPE_full}}, )
			ie_rh = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Int_Ext", Total_Count_IE, Total_SE_IE, Total_Flow_IE, Total_AADT_IE, RMSPE_IE}}, )
			rh_1 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 1", Total_Count_1, Total_SE_1, Total_Flow_1, Total_AADT_1, RMSPE_1}}, )
			rh_2 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 2", Total_Count_2, Total_SE_2, Total_Flow_2, Total_AADT_2, RMSPE_2}}, )
			rh_3 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 3", Total_Count_3, Total_SE_3, Total_Flow_3, Total_AADT_3, RMSPE_3}}, )
			rh_30 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 30", Total_Count_30, Total_SE_30, Total_Flow_30, Total_AADT_30, RMSPE_30}}, )
			rh_40 = AddRecords(RMSPE_out2015, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 40", Total_Count_40, Total_SE_40, Total_Flow_40, Total_AADT_40, RMSPE_40}}, )

			SetView("FinalViewFY")
			qry_VMT_VT = "Select * where Centroid_Connector <> 1 and Tot_Flow2015 > 0 and [Vermont?] = 1"
			n_vt_out = SelectByQuery("VT Output Set", "Several", qry_VMT_VT)

			vmt_output_vecs_by_link = GetDataVectors("FinalViewFY|VT Output Set", {"[Town or City]","Length", "AB_Flow_TRUCK_VTs", "BA_Flow_TRUCK_VTs", "AB_Flow_PassCar_VTs_A", "BA_Flow_PassCar_VTs_A", "AB_Flow_PassCar_VTs_B","BA_Flow_PassCar_VTs_B", "AB_Flow_PassCar_VTs_C", "BA_Flow_PassCar_VTs_C", "AB_Flow_PassCar_VTs_D", "BA_Flow_PassCar_VTs_D", "AB_Flow_PassCar_VTs_E", "BA_Flow_PassCar_VTs_E", "AB_Flow_PassCar_VTs_F", "BA_Flow_PassCar_VTs_F", "AB_Flow_PassCar_VTs_G", "BA_Flow_PassCar_VTs_G"}, {{"Column Based", "True"}, {"Missing as Zero", "True"}, {"Sort Order", {{"[Town or City]", "Ascending"}}}})

			unique_towns = SortVector(vmt_output_vecs_by_link[1],{{"Unique","True"}})
			town_length = unique_towns.length
			agg_Truck_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_A_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_B_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_C_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_D_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_E_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_F_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_G_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})

			for s = 1 to town_length do
				for t = 1 to n_vt_out do
					if vmt_output_vecs_by_link[1][t] = unique_towns[s] then do
						agg_Truck_VMTs[s] = agg_Truck_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[3][t] + vmt_output_vecs_by_link[4][t])
						agg_PassCar_A_VMTs[s] = agg_PassCar_A_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[5][t] + vmt_output_vecs_by_link[6][t])
						agg_PassCar_B_VMTs[s] = agg_PassCar_B_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[7][t] + vmt_output_vecs_by_link[8][t])
						agg_PassCar_C_VMTs[s] = agg_PassCar_C_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[9][t] + vmt_output_vecs_by_link[10][t])
						agg_PassCar_D_VMTs[s] = agg_PassCar_D_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[11][t] + vmt_output_vecs_by_link[12][t])
						agg_PassCar_E_VMTs[s] = agg_PassCar_E_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[13][t] + vmt_output_vecs_by_link[14][t])
						agg_PassCar_F_VMTs[s] = agg_PassCar_F_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[15][t] + vmt_output_vecs_by_link[16][t])
						agg_PassCar_G_VMTs[s] = agg_PassCar_G_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[17][t] + vmt_output_vecs_by_link[18][t])
						end
					end
				end

			//Open the Vehicle Class Fractions Table and read its fields into vectors
			veh_class_mpg_table = input_dir + "\\MPGeCombinedbyClass_AllYears.bin"
			veh_class_mpg_vw = OpenTable("Veh_Class_MPGs", "FFB", {veh_class_mpg_table},)
			veh_class_mpg_fields = GetTableStructure(veh_class_mpg_vw)
			veh_class_mpgs = GetDataVectors(veh_class_mpg_vw + "|", {veh_class_mpg_fields[2][1],veh_class_mpg_fields[3][1],veh_class_mpg_fields[4][1],veh_class_mpg_fields[5][1],veh_class_mpg_fields[6][1],veh_class_mpg_fields[7][1]},)

			//In the calculation of fuel used, Classes A through F contribute, but Class G does not
			Fuel_Used = agg_Truck_VMTs/veh_class_mpgs[4][1] + agg_PassCar_A_VMTs/veh_class_mpgs[4][2] + agg_PassCar_B_VMTs/veh_class_mpgs[4][3] + agg_PassCar_C_VMTs/veh_class_mpgs[4][4] + agg_PassCar_D_VMTs/veh_class_mpgs[4][5] + agg_PassCar_E_VMTs/veh_class_mpgs[4][6] + agg_PassCar_F_VMTs/veh_class_mpgs[4][7]

			//Open the Vehicle Class Emissions Table and read its fields into vectors
			veh_class_co2_table = input_dir + "\\CO2EmissionsbyClass_AllYears.bin"
			veh_class_co2_vw = OpenTable("Veh_Class_CO2", "FFB", {veh_class_co2_table},)
			veh_class_co2_fields = GetTableStructure(veh_class_co2_vw)
			veh_class_co2 = GetDataVectors(veh_class_co2_vw + "|", {veh_class_co2_fields[2][1],veh_class_co2_fields[3][1],veh_class_co2_fields[4][1],veh_class_co2_fields[5][1]},)

			//Calculate carbon emitted (only for classes A thru F)
			Tons_Carbon = (agg_Truck_VMTs*veh_class_co2[2][1] + agg_PassCar_A_VMTs*veh_class_co2[2][2] + agg_PassCar_B_VMTs*veh_class_co2[2][3] + agg_PassCar_C_VMTs*veh_class_co2[2][4] + agg_PassCar_D_VMTs*veh_class_co2[2][5] + agg_PassCar_E_VMTs*veh_class_co2[2][6] + agg_PassCar_F_VMTs*veh_class_co2[2][7])/1000000

			statewide_vmt = VectorStatistic(agg_Truck_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_A_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_B_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_C_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_D_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_E_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_F_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_G_VMTs, "Sum", )
			total_fuel_used = VectorStatistic(Fuel_Used, "Sum", )
			total_carbon_emissions = VectorStatistic(Tons_Carbon, "Sum", )

			// //Create and populate the VMT Outputs table
			VMT_out = CreateTable("VMT in Towns", fy_outpath + "\\VMTinTowns" + fy_str + ".bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"}, {"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"}, {"VMT_Class_C", "Real", 16, 0, "No"}, {"VMT_Class_D", "Real", 16, 0, "No"},{"VMT_Class_E", "Real", 16, 0, "No"}, {"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			AddRecords("VMT in Towns", , , {{"Empty Records", town_length}})
			SetDataVectors("VMT in Towns|", {{"Town", unique_towns}, {"VMT_Truck", agg_Truck_VMTs}, {"VMT_Class_A", agg_PassCar_A_VMTs}, {"VMT_Class_B", agg_PassCar_B_VMTs}, {"VMT_Class_C", agg_PassCar_C_VMTs}, {"VMT_Class_D", agg_PassCar_D_VMTs}, {"VMT_Class_E", agg_PassCar_E_VMTs}, {"VMT_Class_F", agg_PassCar_F_VMTs}, {"VMT_Class_G", agg_PassCar_G_VMTs}, {"Ge Fuel Used (gal)", Fuel_Used}, {"Carbon Emissions (mT)", Tons_Carbon}}, )
			AddRecord("VMT in Towns", {{"Town", "All"}, {"VMT_Truck", VectorStatistic(agg_Truck_VMTs, "Sum", )}, {"VMT_Class_A", VectorStatistic(agg_PassCar_A_VMTs, "Sum", )}, {"VMT_Class_B", VectorStatistic(agg_PassCar_B_VMTs, "Sum", )}, {"VMT_Class_C", VectorStatistic(agg_PassCar_C_VMTs, "Sum", )}, {"VMT_Class_D", VectorStatistic(agg_PassCar_D_VMTs, "Sum", )}, {"VMT_Class_E", VectorStatistic(agg_PassCar_E_VMTs, "Sum", )}, {"VMT_Class_F", VectorStatistic(agg_PassCar_F_VMTs, "Sum", )}, {"VMT_Class_G", VectorStatistic(agg_PassCar_G_VMTs, "Sum", )}, {"Ge Fuel Used (gal)", total_fuel_used}, {"Carbon Emissions (mT)", total_carbon_emissions}})

			//The second table is for VMT that occurred by origin town
			//Calculate shortest paths in miles
			Opts = null
			Opts.Input.Network = fynet
			Opts.Input.[Origin Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Origin Set", "Select * where Centroid = 1"}
			Opts.Input.[Destination Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Destination Set", "Select * where Centroid = 1"}
			Opts.Input.[Via Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes"}
			Opts.Field.Minimize = "Length"
			Opts.Field.Nodes = "[VT Region Nodes].ID"
			Opts.Flag = {}
			Opts.Output.[Output Matrix].Label = "Shortest Path"
			Opts.Output.[Output Matrix].Compression = 1
			Opts.Output.[Output Matrix].[File Name] = fy_outpath + "\\SPMAT-Length" + fy_str + ".mtx"
			ret_value_spmat = RunMacro("TCB Run Procedure", "TCSPMAT", Opts, &Ret)

			//Make a new index back to the TAZ IDs
			sp_length_mat_path = fy_outpath + "\\SPMAT-Length" + fy_str + ".mtx"

			Opts = null
			Opts.Input.[Current Matrix] = sp_length_mat_path
			Opts.Input.[Index Type] = "Both"
			Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
			Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
			Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
			Opts.Output.[New Index] = "TAZ IDs"
			ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

			//New index back to Towns
			Opts = null
			Opts.Input.[Current Matrix] = sp_length_mat_path
			Opts.Input.[Index Type] = "Both"
			Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
			Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
			Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "Town"}
			Opts.Output.[New Index] = "Town IDs"
			ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

			//Make new cores in it for the VMT
			Opts = null
			Opts.Input.[Input Matrix] = sp_length_mat_path
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_A"
			ret_value_nc10 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_B"
			ret_value_nc11 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_C"
			ret_value_nc12 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_D"
			ret_value_nc13 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_E"
			ret_value_nc14 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_F"
			ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_G"
			ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)	
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "TRUCK_VMT"
			ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)	

			//Get currencies on the new SP length matrix and the trip matrix
			sp_length_taz_mc1 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "Length", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc2 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_A", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc3 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_B", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc4 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_C", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc5 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_D", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc6 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_E", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc7 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_F", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc8 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_G", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc9 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "TRUCK_VMT", "TAZ IDs", "TAZ IDs")
			tazid_mc_array = CreateMatrixCurrencies(gravity_out, "TAZ IDs", "TAZ IDs",)

			//Multiply the SP matrix by the vehicle trip matrices
			sp_length_taz_mc2 := tazid_mc_array.[PassCar_VTs_A]*sp_length_taz_mc1
			sp_length_taz_mc3 := tazid_mc_array.[PassCar_VTs_B]*sp_length_taz_mc1
			sp_length_taz_mc4 := tazid_mc_array.[PassCar_VTs_C]*sp_length_taz_mc1
			sp_length_taz_mc5 := tazid_mc_array.[PassCar_VTs_D]*sp_length_taz_mc1
			sp_length_taz_mc6 := tazid_mc_array.[PassCar_VTs_E]*sp_length_taz_mc1
			sp_length_taz_mc7 := tazid_mc_array.[PassCar_VTs_F]*sp_length_taz_mc1
			sp_length_taz_mc8 := tazid_mc_array.[PassCar_VTs_G]*sp_length_taz_mc1
			sp_length_taz_mc9 := tazid_mc_array.[TRUCK_VTs]*sp_length_taz_mc1

			Opts = null
			Opts.Input.[Matrix Currency] = {sp_length_mat_path, "PassCar_VMT_G", "Origin", "Destination"}
			Opts.Input.[Aggregation View] = {new_path + "\\GIS Files\\Model_ARN2.DBD|VT Region Nodes", "VT Region Nodes"}
			Opts.Global.[Row Names] = {"[VT Region Nodes].ID", "[VT Region Nodes].Town"}
			Opts.Global.[Column Names] = {"[VT Region Nodes].ID", "[VT Region Nodes].Town"}
			Opts.Global.Cores = {"PassCar_VMT_A", "PassCar_VMT_B", "PassCar_VMT_C", "PassCar_VMT_D", "PassCar_VMT_E", "PassCar_VMT_F", "PassCar_VMT_G", "TRUCK_VMT"}
			Opts.Output.[Aggregated Matrix].Label = "Aggregated Matrix"
			Opts.Output.[Aggregated Matrix].Type = "float"
			Opts.Output.[Aggregated Matrix].Compression = 1
			Opts.Output.[Aggregated Matrix].[File Name] = fy_outpath + "\\AggregatedbyTown.MTX"
			Opts.Output.[Aggregated Matrix].Aggregation = "Sum"
			Opts.Output.[Aggregated Matrix].Cores = {"PassCar_VMT_A", "PassCar_VMT_B", "PassCar_VMT_C", "PassCar_VMT_D", "PassCar_VMT_E", "PassCar_VMT_F", "PassCar_VMT_G", "TRUCK_VMT"}

			ret_ok = RunMacro("TCB Run Operation", "Aggregate Matrix", Opts, &Ret)

			//Open the aggregated matrix and get its currencies
			sp_length_town_mc1 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_A", "Row_Town", "Col_Town")
			sp_length_town_mc2 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_B", "Row_Town", "Col_Town")
			sp_length_town_mc3 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_C", "Row_Town", "Col_Town")
			sp_length_town_mc4 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_D", "Row_Town", "Col_Town")
			sp_length_town_mc5 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_E", "Row_Town", "Col_Town")
			sp_length_town_mc6 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_F", "Row_Town", "Col_Town")
			sp_length_town_mc7 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_G", "Row_Town", "Col_Town")
			sp_length_town_mc8 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of TRUCK_VMT", "Row_Town", "Col_Town")

			//Sum the town-origin VMT matrices by row to get array of sums by town
			town_origin_VMT_A = GetMatrixMarginals(sp_length_town_mc1, "Sum", "row")
			town_origin_VMT_B = GetMatrixMarginals(sp_length_town_mc2, "Sum", "row")
			town_origin_VMT_C = GetMatrixMarginals(sp_length_town_mc3, "Sum", "row")
			town_origin_VMT_D = GetMatrixMarginals(sp_length_town_mc4, "Sum", "row")
			town_origin_VMT_E = GetMatrixMarginals(sp_length_town_mc5, "Sum", "row")
			town_origin_VMT_F = GetMatrixMarginals(sp_length_town_mc6, "Sum", "row")
			town_origin_VMT_G = GetMatrixMarginals(sp_length_town_mc7, "Sum", "row")
			town_origin_VMT_Truck = GetMatrixMarginals(sp_length_town_mc8, "Sum", "row")
			m = OpenMatrix(fy_outpath + "\\AggregatedbyTown.MTX", )
			town_origin_IDs = GetMatrixIndexIDs(m, "Row_Town")

			vmt_tabl_length = town_origin_VMT_Truck.length

			//Get origin town names
			taz_layer_info = GetLayerInfo("Vermont TAZs")
			taz_viewfs = GetFields(taz_layer_info[11], "All")
			taz_view_vecs = GetDataVectors(taz_layer_info[11] + "|", taz_viewfs[1], )
			taz_view_length = taz_view_vecs[1].length

			//Loop through the town codes and names to fill a new array with names
			dim town_origin_names[vmt_tabl_length]
			dim curr_codes[taz_view_length]
			dim curr_names[taz_view_length]
			curr_codes = V2A(taz_view_vecs[6])
			curr_names = V2A(taz_view_vecs[7])

			for z = 1 to vmt_tabl_length do
				for q = 1 to taz_view_length do
					if curr_codes[q] = town_origin_IDs[z] then do
						town_origin_names[z] = curr_names[q]
						end
					end
				end

			//Make a table of origin towns, VMT by vehicle class, gasoline used, and carbon emitted, and fill it with the arrays above
			dim Fuel_Used_to[vmt_tabl_length]
			dim Tons_Carbon_to[vmt_tabl_length]

			//Calculate fuel used (only for classes A thru F)
			for x = 1 to vmt_tabl_length do
				Fuel_Used_to[x] = town_origin_VMT_Truck[x]/veh_class_mpgs[3][1] + town_origin_VMT_A[x]/veh_class_mpgs[3][2] + town_origin_VMT_B[x]/veh_class_mpgs[3][3] + town_origin_VMT_C[x]/veh_class_mpgs[3][4] + town_origin_VMT_D[x]/veh_class_mpgs[3][5] + town_origin_VMT_E[x]/veh_class_mpgs[3][6] + town_origin_VMT_F[x]/veh_class_mpgs[3][7]
				end

			//Calculate carbon emitted (only for classes A thru F)
			for y = 1 to vmt_tabl_length do
				Tons_Carbon_to[y] = (town_origin_VMT_Truck[y]*veh_class_co2[1][1] + town_origin_VMT_A[y]*veh_class_co2[1][2] + town_origin_VMT_B[y]*veh_class_co2[1][3] + town_origin_VMT_C[y]*veh_class_co2[1][4] + town_origin_VMT_D[y]*veh_class_co2[1][5] + town_origin_VMT_E[y]*veh_class_co2[1][6] + town_origin_VMT_F[y]*veh_class_co2[1][7])/1000000
				end

			VMT_to_out = CreateTable("VMT by Towns", fy_outpath + "\\VMTbyTowns" + fy_str + ".bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"}, {"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"}, {"VMT_Class_C", "Real", 16, 0, "No"}, {"VMT_Class_D", "Real", 16, 0, "No"}, {"VMT_Class_E", "Real", 16, 0, "No"}, {"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			AddRecords("VMT by Towns", , , {{"Empty Records", vmt_tabl_length}})
			SetDataVectors("VMT by Towns|", {{"Town", A2V(town_origin_names)}, {"VMT_Truck", A2V(town_origin_VMT_Truck)}, {"VMT_Class_A", A2V(town_origin_VMT_A)}, {"VMT_Class_B", A2V(town_origin_VMT_B)}, {"VMT_Class_C", A2V(town_origin_VMT_C)}, {"VMT_Class_D", A2V(town_origin_VMT_D)}, {"VMT_Class_E", A2V(town_origin_VMT_E)}, {"VMT_Class_F", A2V(town_origin_VMT_F)}, {"VMT_Class_G", A2V(town_origin_VMT_G)}, {"Ge Fuel Used (gal)", A2V(Fuel_Used_to)}, {"Carbon Emissions (mT)", A2V(Tons_Carbon_to)}}, )
				
			CloseView(RMSPE_out2015)
			CloseView(FlowViewFY)
			CloseView(FinalViewFY)
				
			end

        if period = 9 then do
			
			//Open Link Flow Table and join it to the link layer table
			FlowViewFY  = OpenTable("FlowViewFY", "FFB", {fy_outpath + "\\MMA_LinkFlow" + fy_str + ".bin"}, )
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
			Both_AADT_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			Both_AADT_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)
			ABonly_AADT_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links].[2019_AB_AADT]",)
			BAonly_AADT_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links].[2019_BA_AADT]",)

			//Get vectors for flow fields for the Full set
			Both_Flow_vecAB = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			Both_Flow_vecBA = GetDataVector(link_layer_info[11] + "|Both RMSPE Set", "[VT Region Links].[BA_Flow2019]",)
			ABonly_Flow_vec = GetDataVector(link_layer_info[11] + "|AB Only RMSPE Set", "[VT Region Links].[AB_Flow2019]",)
			BAonly_Flow_vec = GetDataVector(link_layer_info[11] + "|BA Only RMSPE Set", "[VT Region Links].[BA_Flow2019]",)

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
			Both_Flow_vecABsum = VectorStatistic(Both_Flow_vecAB, "Sum", {"True",, })
			Both_Flow_vecBAsum = VectorStatistic(Both_Flow_vecBA, "Sum", {"True",, })
			Both_AADT_vecABsum = VectorStatistic(Both_AADT_vecAB, "Sum", {"True",, })
			Both_AADT_vecBAsum = VectorStatistic(Both_AADT_vecBA, "Sum", {"True",, })

			Total_SE = Both_SE_vecABsum + Both_SE_vecBAsum
			Total_Flow = Both_Flow_vecABsum + Both_Flow_vecBAsum
			Total_Count = n_both
			Total_AADT = Both_AADT_vecABsum + Both_AADT_vecBAsum

			RMSPE_full = (pow((Total_SE)/(Total_Count),.5))/((Total_Flow)/(Total_Count))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 1
			Both_SE_vecABsum_1 = VectorStatistic(Both_SE_vecAB_1, "Sum", {"True",, })
			Both_SE_vecBAsum_1 = VectorStatistic(Both_SE_vecBA_1, "Sum", {"True",, }) 
			Both_Flow_vecABsum_1 = VectorStatistic(Both_Flow_vecAB_1, "Sum", {"True",, })
			Both_Flow_vecBAsum_1 = VectorStatistic(Both_Flow_vecBA_1, "Sum", {"True",, })
			Both_AADT_vecABsum_1 = VectorStatistic(Both_AADT_vecAB_1, "Sum", {"True",, })
			Both_AADT_vecBAsum_1 = VectorStatistic(Both_AADT_vecBA_1, "Sum", {"True",, })

			Total_SE_1 = Both_SE_vecABsum_1 + Both_SE_vecBAsum_1
			Total_Flow_1 = Both_Flow_vecABsum_1 + Both_Flow_vecBAsum_1
			Total_Count_1 = n_both_1
			Total_AADT_1 = Both_AADT_vecABsum_1 + Both_AADT_vecBAsum_1

			RMSPE_1 = (pow((Total_SE_1)/(Total_Count_1),.5))/((Total_Flow_1)/(Total_Count_1))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 2
			Both_SE_vecABsum_2 = VectorStatistic(Both_SE_vecAB_2, "Sum", {"True",, })
			Both_SE_vecBAsum_2 = VectorStatistic(Both_SE_vecBA_2, "Sum", {"True",, }) 
			Both_Flow_vecABsum_2 = VectorStatistic(Both_Flow_vecAB_2, "Sum", {"True",, })
			Both_Flow_vecBAsum_2 = VectorStatistic(Both_Flow_vecBA_2, "Sum", {"True",, })
			Both_AADT_vecABsum_2 = VectorStatistic(Both_AADT_vecAB_2, "Sum", {"True",, })
			Both_AADT_vecBAsum_2 = VectorStatistic(Both_AADT_vecBA_2, "Sum", {"True",, })

			Total_AADT_2 = Both_AADT_vecABsum_2 + Both_AADT_vecBAsum_2

			Total_SE_2 = Both_SE_vecABsum_2 + Both_SE_vecBAsum_2
			Total_Flow_2 = Both_Flow_vecABsum_2 + Both_Flow_vecBAsum_2
			Total_Count_2 = n_both_2

			RMSPE_2 = (pow((Total_SE_2)/(Total_Count_2),.5))/((Total_Flow_2)/(Total_Count_2))

			//Do the final RMSPE calculation for the Internal set with AOT Functional Class = 3
			Both_SE_vecABsum_3 = VectorStatistic(Both_SE_vecAB_3, "Sum", {"True",, })
			Both_SE_vecBAsum_3 = VectorStatistic(Both_SE_vecBA_3, "Sum", {"True",, }) 
			Both_Flow_vecABsum_3 = VectorStatistic(Both_Flow_vecAB_3, "Sum", {"True",, })
			Both_Flow_vecBAsum_3 = VectorStatistic(Both_Flow_vecBA_3, "Sum", {"True",, })
			Both_AADT_vecABsum_3 = VectorStatistic(Both_AADT_vecAB_3, "Sum", {"True",, })
			Both_AADT_vecBAsum_3 = VectorStatistic(Both_AADT_vecBA_3, "Sum", {"True",, })

			Total_AADT_3 = Both_AADT_vecABsum_3 + Both_AADT_vecBAsum_3

			Total_SE_3 = Both_SE_vecABsum_3 + Both_SE_vecBAsum_3
			Total_Flow_3 = Both_Flow_vecABsum_3 + Both_Flow_vecBAsum_3
			Total_Count_3 = n_both_3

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
            if n_both_50 > 0 then do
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
                end
            else do
                RMSPE_50 = 0
                end

			RMSPE_out2019 = CreateTable("RMSPE Outputs", fy_outpath + "\\RMSPE_Outputs2019.bin", "FFB", {{"Set", "String", 20, null, "No"}, {"Count", "Integer", 12, null, "No"}, {"Sum of SEs", "Real", 16, 0, "No"}, {"Sum of Flows", "Real", 16, 0, "No"}, {"Sum of AADTs", "Real", 16, 0, "No"}, {"RMSPE", "Real", 12, 3, "No"}})

			full_rh = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Full", Total_Count, Total_SE, Total_Flow, Total_AADT, RMSPE_full}}, )
			ie_rh = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"Int_Ext", Total_Count_IE, Total_SE_IE, Total_Flow_IE, Total_AADT_IE, RMSPE_IE}}, )
			rh_1 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 1", Total_Count_1, Total_SE_1, Total_Flow_1, Total_AADT_1, RMSPE_1}}, )
			rh_2 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 2", Total_Count_2, Total_SE_2, Total_Flow_2, Total_AADT_2, RMSPE_2}}, )
			rh_3 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 3", Total_Count_3, Total_SE_3, Total_Flow_3, Total_AADT_3, RMSPE_3}}, )
			rh_30 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 30", Total_Count_30, Total_SE_30, Total_Flow_30, Total_AADT_30, RMSPE_30}}, )
			rh_40 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 40", Total_Count_40, Total_SE_40, Total_Flow_40, Total_AADT_40, RMSPE_40}}, )
			rh_50 = AddRecords(RMSPE_out2019, {"Set", "Count", "Sum of SEs", "Sum of Flows", "Sum of AADTs", "RMSPE"},{{"AOT FC = 50", Total_Count_50, Total_SE_50, Total_Flow_50, Total_AADT_50, RMSPE_50}}, )

			SetView("FinalViewFY")
			qry_VMT_VT = "Select * where Centroid_Connector <> 1 and Tot_Flow2019 > 0 and [Vermont?] = 1"
			n_vt_out = SelectByQuery("VT Output Set", "Several", qry_VMT_VT)

			vmt_output_vecs_by_link = GetDataVectors("FinalViewFY|VT Output Set", {"[Town or City]","Length", "AB_Flow_TRUCK_VTs", "BA_Flow_TRUCK_VTs", "AB_Flow_PassCar_VTs_A", "BA_Flow_PassCar_VTs_A", "AB_Flow_PassCar_VTs_B","BA_Flow_PassCar_VTs_B", "AB_Flow_PassCar_VTs_C", "BA_Flow_PassCar_VTs_C", "AB_Flow_PassCar_VTs_D", "BA_Flow_PassCar_VTs_D", "AB_Flow_PassCar_VTs_E", "BA_Flow_PassCar_VTs_E", "AB_Flow_PassCar_VTs_F", "BA_Flow_PassCar_VTs_F", "AB_Flow_PassCar_VTs_G", "BA_Flow_PassCar_VTs_G"}, {{"Column Based", "True"}, {"Missing as Zero", "True"}, {"Sort Order", {{"[Town or City]", "Ascending"}}}})

			unique_towns = SortVector(vmt_output_vecs_by_link[1],{{"Unique","True"}})
			town_length = unique_towns.length
			agg_Truck_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_A_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_B_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_C_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_D_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_E_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_F_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_G_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})

			for s = 1 to town_length do
				for t = 1 to n_vt_out do
					if vmt_output_vecs_by_link[1][t] = unique_towns[s] then do
						agg_Truck_VMTs[s] = agg_Truck_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[3][t] + vmt_output_vecs_by_link[4][t])
						agg_PassCar_A_VMTs[s] = agg_PassCar_A_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[5][t] + vmt_output_vecs_by_link[6][t])
						agg_PassCar_B_VMTs[s] = agg_PassCar_B_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[7][t] + vmt_output_vecs_by_link[8][t])
						agg_PassCar_C_VMTs[s] = agg_PassCar_C_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[9][t] + vmt_output_vecs_by_link[10][t])
						agg_PassCar_D_VMTs[s] = agg_PassCar_D_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[11][t] + vmt_output_vecs_by_link[12][t])
						agg_PassCar_E_VMTs[s] = agg_PassCar_E_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[13][t] + vmt_output_vecs_by_link[14][t])
						agg_PassCar_F_VMTs[s] = agg_PassCar_F_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[15][t] + vmt_output_vecs_by_link[16][t])
						agg_PassCar_G_VMTs[s] = agg_PassCar_G_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[17][t] + vmt_output_vecs_by_link[18][t])
						end
					end
				end

			//Open the Vehicle Class Fractions Table and read its fields into vectors
			veh_class_mpg_table = input_dir + "\\MPGeCombinedbyClass_AllYears.bin"
			veh_class_mpg_vw = OpenTable("Veh_Class_MPGs", "FFB", {veh_class_mpg_table},)
			veh_class_mpg_fields = GetTableStructure(veh_class_mpg_vw)
			veh_class_mpgs = GetDataVectors(veh_class_mpg_vw + "|", {veh_class_mpg_fields[2][1],veh_class_mpg_fields[3][1],veh_class_mpg_fields[4][1],veh_class_mpg_fields[5][1],veh_class_mpg_fields[6][1],veh_class_mpg_fields[7][1]},)

			Fuel_Used = agg_Truck_VMTs/veh_class_mpgs[4][1] + agg_PassCar_A_VMTs/veh_class_mpgs[4][2] + agg_PassCar_B_VMTs/veh_class_mpgs[4][3] + agg_PassCar_C_VMTs/veh_class_mpgs[4][4] + agg_PassCar_D_VMTs/veh_class_mpgs[4][5] + agg_PassCar_E_VMTs/veh_class_mpgs[4][6] + agg_PassCar_F_VMTs/veh_class_mpgs[4][7]

			//Open the Vehicle Class Emissions Table and read its fields into vectors
			veh_class_co2_table = input_dir + "\\CO2EmissionsbyClass_AllYears.bin"
			veh_class_co2_vw = OpenTable("Veh_Class_CO2", "FFB", {veh_class_co2_table},)
			veh_class_co2_fields = GetTableStructure(veh_class_co2_vw)
			veh_class_co2 = GetDataVectors(veh_class_co2_vw + "|", {veh_class_co2_fields[2][1],veh_class_co2_fields[3][1],veh_class_co2_fields[4][1],veh_class_co2_fields[5][1]},)

			//Calculate carbon emitted (only for classes A thru F)
			Tons_Carbon = (agg_Truck_VMTs*veh_class_co2[2][1] + agg_PassCar_A_VMTs*veh_class_co2[2][2] + agg_PassCar_B_VMTs*veh_class_co2[2][3] + agg_PassCar_C_VMTs*veh_class_co2[2][4] + agg_PassCar_D_VMTs*veh_class_co2[2][5] + agg_PassCar_E_VMTs*veh_class_co2[2][6] + agg_PassCar_F_VMTs*veh_class_co2[2][7])/1000000

			statewide_vmt = VectorStatistic(agg_Truck_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_A_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_B_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_C_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_D_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_E_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_F_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_G_VMTs, "Sum", )
			total_fuel_used = VectorStatistic(Fuel_Used, "Sum", )
			total_carbon_emissions = VectorStatistic(Tons_Carbon, "Sum", )

			// //Create and populate the VMT Outputs table
			VMT_out = CreateTable("VMT in Towns", fy_outpath + "\\VMTinTowns" + fy_str + ".bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"},{"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"},{"VMT_Class_C", "Real", 16, 0, "No"},{"VMT_Class_D", "Real", 16, 0, "No"},{"VMT_Class_E", "Real", 16, 0, "No"},{"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			AddRecords("VMT in Towns", , , {{"Empty Records", town_length}})
			SetDataVectors("VMT in Towns|", {{"Town", unique_towns}, {"VMT_Truck", agg_Truck_VMTs}, {"VMT_Class_A", agg_PassCar_A_VMTs}, {"VMT_Class_B", agg_PassCar_B_VMTs}, {"VMT_Class_C", agg_PassCar_C_VMTs}, {"VMT_Class_D", agg_PassCar_D_VMTs}, {"VMT_Class_E", agg_PassCar_E_VMTs}, {"VMT_Class_F", agg_PassCar_F_VMTs}, {"VMT_Class_G", agg_PassCar_G_VMTs}, {"Ge Fuel Used (gal)", Fuel_Used}, {"Carbon Emissions (mT)", Tons_Carbon}}, )
			AddRecord("VMT in Towns", {{"Town", "All"}, {"VMT_Truck", VectorStatistic(agg_Truck_VMTs, "Sum", )}, {"VMT_Class_A", VectorStatistic(agg_PassCar_A_VMTs, "Sum", )}, {"VMT_Class_B", VectorStatistic(agg_PassCar_B_VMTs, "Sum", )}, {"VMT_Class_C", VectorStatistic(agg_PassCar_C_VMTs, "Sum", )}, {"VMT_Class_D",VectorStatistic(agg_PassCar_D_VMTs, "Sum", )}, {"VMT_Class_E", VectorStatistic(agg_PassCar_E_VMTs, "Sum", )}, {"VMT_Class_F", VectorStatistic(agg_PassCar_F_VMTs, "Sum", )}, {"VMT_Class_G", VectorStatistic(agg_PassCar_G_VMTs, "Sum", )}, {"Ge Fuel Used (gal)", total_fuel_used}, {"Carbon Emissions (mT)", total_carbon_emissions}})

			//The second table is for VMT that occurred by origin town
			//Calculate shortest paths in miles
			Opts = null
			Opts.Input.Network = fynet
			Opts.Input.[Origin Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Origin Set", "Select * where Centroid = 1"}
			Opts.Input.[Destination Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Destination Set", "Select * where Centroid = 1"}
			Opts.Input.[Via Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes"}
			Opts.Field.Minimize = "Length"
			Opts.Field.Nodes = "[VT Region Nodes].ID"
			Opts.Flag = {}
			Opts.Output.[Output Matrix].Label = "Shortest Path"
			Opts.Output.[Output Matrix].Compression = 1
			Opts.Output.[Output Matrix].[File Name] = fy_outpath + "\\SPMAT-Length" + fy_str + ".mtx"
			ret_value_spmat = RunMacro("TCB Run Procedure", "TCSPMAT", Opts, &Ret)

			//Make a new index back to the TAZ IDs
			sp_length_mat_path = fy_outpath + "\\SPMAT-Length" + fy_str + ".mtx"

			Opts = null
			Opts.Input.[Current Matrix] = sp_length_mat_path
			Opts.Input.[Index Type] = "Both"
			Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
			Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
			Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
			Opts.Output.[New Index] = "TAZ IDs"
			ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

			//New index back to Towns
			Opts = null
			Opts.Input.[Current Matrix] = sp_length_mat_path
			Opts.Input.[Index Type] = "Both"
			Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
			Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
			Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "Town"}
			Opts.Output.[New Index] = "Town IDs"
			ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

			//Make new cores in it for the VMT
			Opts = null
			Opts.Input.[Input Matrix] = sp_length_mat_path
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_A"
			ret_value_nc10 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_B"
			ret_value_nc11 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_C"
			ret_value_nc12 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_D"
			ret_value_nc13 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_E"
			ret_value_nc14 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_F"
			ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_G"
			ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)	
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "TRUCK_VMT"
			ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)	

			//Get currencies on the new SP length matrix and the trip matrix
			sp_length_taz_mc1 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "Length", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc2 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_A", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc3 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_B", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc4 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_C", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc5 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_D", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc6 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_E", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc7 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_F", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc8 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_G", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc9 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "TRUCK_VMT", "TAZ IDs", "TAZ IDs")
			tazid_mc_array = CreateMatrixCurrencies(gravity_out, "TAZ IDs", "TAZ IDs",)

			//Multiply the SP matrix by the vehicle trip matrices
			sp_length_taz_mc2 := tazid_mc_array.[PassCar_VTs_A]*sp_length_taz_mc1
			sp_length_taz_mc3 := tazid_mc_array.[PassCar_VTs_B]*sp_length_taz_mc1
			sp_length_taz_mc4 := tazid_mc_array.[PassCar_VTs_C]*sp_length_taz_mc1
			sp_length_taz_mc5 := tazid_mc_array.[PassCar_VTs_D]*sp_length_taz_mc1
			sp_length_taz_mc6 := tazid_mc_array.[PassCar_VTs_E]*sp_length_taz_mc1
			sp_length_taz_mc7 := tazid_mc_array.[PassCar_VTs_F]*sp_length_taz_mc1
			sp_length_taz_mc8 := tazid_mc_array.[PassCar_VTs_G]*sp_length_taz_mc1
			sp_length_taz_mc9 := tazid_mc_array.[TRUCK_VTs]*sp_length_taz_mc1

			Opts = null
			Opts.Input.[Matrix Currency] = {sp_length_mat_path, "PassCar_VMT_G", "Origin", "Destination"}
			Opts.Input.[Aggregation View] = {new_path + "\\GIS Files\\Model_ARN2.DBD|VT Region Nodes", "VT Region Nodes"}
			Opts.Global.[Row Names] = {"[VT Region Nodes].ID", "[VT Region Nodes].Town"}
			Opts.Global.[Column Names] = {"[VT Region Nodes].ID", "[VT Region Nodes].Town"}
			Opts.Global.Cores = {"PassCar_VMT_A", "PassCar_VMT_B", "PassCar_VMT_C", "PassCar_VMT_D", "PassCar_VMT_E", "PassCar_VMT_F", "PassCar_VMT_G", "TRUCK_VMT"}
			Opts.Output.[Aggregated Matrix].Label = "Aggregated Matrix"
			Opts.Output.[Aggregated Matrix].Type = "float"
			Opts.Output.[Aggregated Matrix].Compression = 1
			Opts.Output.[Aggregated Matrix].[File Name] = fy_outpath + "\\AggregatedbyTown.MTX"
			Opts.Output.[Aggregated Matrix].Aggregation = "Sum"
			Opts.Output.[Aggregated Matrix].Cores = {"PassCar_VMT_A", "PassCar_VMT_B", "PassCar_VMT_C", "PassCar_VMT_D", "PassCar_VMT_E", "PassCar_VMT_F", "PassCar_VMT_G", "TRUCK_VMT"}

			ret_ok = RunMacro("TCB Run Operation", "Aggregate Matrix", Opts, &Ret)

			//Open the aggregated matrix and get its currencies
			sp_length_town_mc1 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_A", "Row_Town", "Col_Town")
			sp_length_town_mc2 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_B", "Row_Town", "Col_Town")
			sp_length_town_mc3 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_C", "Row_Town", "Col_Town")
			sp_length_town_mc4 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_D", "Row_Town", "Col_Town")
			sp_length_town_mc5 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_E", "Row_Town", "Col_Town")
			sp_length_town_mc6 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_F", "Row_Town", "Col_Town")
			sp_length_town_mc7 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_G", "Row_Town", "Col_Town")
			sp_length_town_mc8 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of TRUCK_VMT", "Row_Town", "Col_Town")

			//Sum the town-origin VMT matrices by row to get array of sums by town
			town_origin_VMT_A = GetMatrixMarginals(sp_length_town_mc1, "Sum", "row")
			town_origin_VMT_B = GetMatrixMarginals(sp_length_town_mc2, "Sum", "row")
			town_origin_VMT_C = GetMatrixMarginals(sp_length_town_mc3, "Sum", "row")
			town_origin_VMT_D = GetMatrixMarginals(sp_length_town_mc4, "Sum", "row")
			town_origin_VMT_E = GetMatrixMarginals(sp_length_town_mc5, "Sum", "row")
			town_origin_VMT_F = GetMatrixMarginals(sp_length_town_mc6, "Sum", "row")
			town_origin_VMT_G = GetMatrixMarginals(sp_length_town_mc7, "Sum", "row")
			town_origin_VMT_Truck = GetMatrixMarginals(sp_length_town_mc8, "Sum", "row")
			m = OpenMatrix(fy_outpath + "\\AggregatedbyTown.MTX", )
			town_origin_IDs = GetMatrixIndexIDs(m, "Row_Town")

			vmt_tabl_length = town_origin_VMT_Truck.length

			//Get origin town names
			taz_layer_info = GetLayerInfo("Vermont TAZs")
			taz_viewfs = GetFields(taz_layer_info[11], "All")
			taz_view_vecs = GetDataVectors(taz_layer_info[11] + "|", taz_viewfs[1], )
			taz_view_length = taz_view_vecs[1].length

			//Loop through the town codes and names to fill a new array with names
			dim town_origin_names[vmt_tabl_length]
			dim curr_codes[taz_view_length]
			dim curr_names[taz_view_length]
			curr_codes = V2A(taz_view_vecs[6])
			curr_names = V2A(taz_view_vecs[7])

			for z = 1 to vmt_tabl_length do
				for q = 1 to taz_view_length do
					if curr_codes[q] = town_origin_IDs[z] then do
						town_origin_names[z] = curr_names[q]
						end
					end
				end

			//Make a table of origin towns, VMT by vehicle class, gasoline used, and carbon emitted, and fill it with the arrays above
			dim Fuel_Used_to[vmt_tabl_length]
			dim Tons_Carbon_to[vmt_tabl_length]

			//Calculate fuel used (only for classes A thru F)
			for x = 1 to vmt_tabl_length do
				Fuel_Used_to[x] = town_origin_VMT_Truck[x]/veh_class_mpgs[3][1] + town_origin_VMT_A[x]/veh_class_mpgs[3][2] + town_origin_VMT_B[x]/veh_class_mpgs[3][3] + town_origin_VMT_C[x]/veh_class_mpgs[3][4] + town_origin_VMT_D[x]/veh_class_mpgs[3][5] + town_origin_VMT_E[x]/veh_class_mpgs[3][6] + town_origin_VMT_F[x]/veh_class_mpgs[3][7]
				end

			//Calculate carbon emitted (only for classes A thru F)
			for y = 1 to vmt_tabl_length do
				Tons_Carbon_to[y] = (town_origin_VMT_Truck[y]*veh_class_co2[1][1] + town_origin_VMT_A[y]*veh_class_co2[1][2] + town_origin_VMT_B[y]*veh_class_co2[1][3] + town_origin_VMT_C[y]*veh_class_co2[1][4] + town_origin_VMT_D[y]*veh_class_co2[1][5] + town_origin_VMT_E[y]*veh_class_co2[1][6] + town_origin_VMT_F[y]*veh_class_co2[1][7])/1000000
				end

			VMT_to_out = CreateTable("VMT by Towns", fy_outpath + "\\VMTbyTowns" + fy_str + ".bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"}, {"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"}, {"VMT_Class_C", "Real", 16, 0, "No"}, {"VMT_Class_D", "Real", 16, 0, "No"}, {"VMT_Class_E", "Real", 16, 0, "No"}, {"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			AddRecords("VMT by Towns", , , {{"Empty Records", vmt_tabl_length}})
			SetDataVectors("VMT by Towns|", {{"Town", A2V(town_origin_names)}, {"VMT_Truck", A2V(town_origin_VMT_Truck)}, {"VMT_Class_A", A2V(town_origin_VMT_A)}, {"VMT_Class_B", A2V(town_origin_VMT_B)}, {"VMT_Class_C", A2V(town_origin_VMT_C)}, {"VMT_Class_D", A2V(town_origin_VMT_D)}, {"VMT_Class_E", A2V(town_origin_VMT_E)}, {"VMT_Class_F", A2V(town_origin_VMT_F)}, {"VMT_Class_G", A2V(town_origin_VMT_G)}, {"Ge Fuel Used (gal)", A2V(Fuel_Used_to)}, {"Carbon Emissions (mT)", A2V(Tons_Carbon_to)}}, )
				
			CloseView(RMSPE_out2019)
			CloseView(FlowViewFY)
			CloseView(FinalViewFY)
				
			end
        
        if period > 12 then do

			FlowViewFY  = OpenTable("FlowViewFY", "FFB", {fy_outpath + "\\MMA_LinkFlow" + fy_str + ".bin"}, )
			FinalViewFY = JoinViews("FinalViewFY", link_layer_info[11] + "." + "ID", FlowViewFY + "." + "ID1",)

			SetView("FinalViewFY")
			qry_VMT_VT = "Select * where Centroid_Connector <> 1 and Tot_Flow > 0 and [Vermont?] = 1"
			n_vt_out = SelectByQuery("VT Output Set", "Several", qry_VMT_VT)

			vmt_output_vecs_by_link = GetDataVectors("FinalViewFY|VT Output Set", {"[Town or City]","Length", "AB_Flow_TRUCK_VTs", "BA_Flow_TRUCK_VTs", "AB_Flow_PassCar_VTs_A", "BA_Flow_PassCar_VTs_A", "AB_Flow_PassCar_VTs_B","BA_Flow_PassCar_VTs_B", "AB_Flow_PassCar_VTs_C", "BA_Flow_PassCar_VTs_C", "AB_Flow_PassCar_VTs_D", "BA_Flow_PassCar_VTs_D", "AB_Flow_PassCar_VTs_E", "BA_Flow_PassCar_VTs_E", "AB_Flow_PassCar_VTs_F", "BA_Flow_PassCar_VTs_F", "AB_Flow_PassCar_VTs_G", "BA_Flow_PassCar_VTs_G"}, {{"Column Based", "True"}, {"Missing as Zero", "True"}, {"Sort Order", {{"[Town or City]", "Ascending"}}}})

			unique_towns = SortVector(vmt_output_vecs_by_link[1],{{"Unique","True"}})
			town_length = unique_towns.length
			agg_Truck_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_A_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_B_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_C_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_D_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_E_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_F_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})
			agg_PassCar_G_VMTs = Vector(town_length, "Double", {{"Column Based", "True"}, {"Constant", 0}})

			for s = 1 to town_length do
				for t = 1 to n_vt_out do
					if vmt_output_vecs_by_link[1][t] = unique_towns[s] then do
						agg_Truck_VMTs[s] = agg_Truck_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[3][t] + vmt_output_vecs_by_link[4][t])
						agg_PassCar_A_VMTs[s] = agg_PassCar_A_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[5][t] + vmt_output_vecs_by_link[6][t])
						agg_PassCar_B_VMTs[s] = agg_PassCar_B_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[7][t] + vmt_output_vecs_by_link[8][t])
						agg_PassCar_C_VMTs[s] = agg_PassCar_C_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[9][t] + vmt_output_vecs_by_link[10][t])
						agg_PassCar_D_VMTs[s] = agg_PassCar_D_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[11][t] + vmt_output_vecs_by_link[12][t])
						agg_PassCar_E_VMTs[s] = agg_PassCar_E_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[13][t] + vmt_output_vecs_by_link[14][t])
						agg_PassCar_F_VMTs[s] = agg_PassCar_F_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[15][t] + vmt_output_vecs_by_link[16][t])
						agg_PassCar_G_VMTs[s] = agg_PassCar_G_VMTs[s] + vmt_output_vecs_by_link[2][t]*(vmt_output_vecs_by_link[17][t] + vmt_output_vecs_by_link[18][t])
						end
					end
				end

			//Open the Vehicle Class Fractions Table and read its fields into vectors
			veh_class_mpg_table = input_dir + "\\MPGeCombinedbyClass_AllYears.bin"
			veh_class_mpg_vw = OpenTable("Veh_Class_MPGs", "FFB", {veh_class_mpg_table},)
			veh_class_mpg_fields = GetTableStructure(veh_class_mpg_vw)
			veh_class_mpgs = GetDataVectors(veh_class_mpg_vw + "|", {veh_class_mpg_fields[2][1],veh_class_mpg_fields[3][1],veh_class_mpg_fields[4][1],veh_class_mpg_fields[5][1],veh_class_mpg_fields[6][1],veh_class_mpg_fields[7][1]},)

			statewide_vmt = VectorStatistic(agg_Truck_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_A_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_B_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_C_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_D_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_E_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_F_VMTs, "Sum", ) + VectorStatistic(agg_PassCar_G_VMTs, "Sum", )

			fy_TRUCK_MPG = veh_class_mpgs[5][1]*Pow(veh_class_mpgs[6][1] + 1, period - 11)
			fy_ClassA_MPG = veh_class_mpgs[5][2]*Pow(veh_class_mpgs[6][2] + 1, period - 11)
			fy_ClassB_MPG = veh_class_mpgs[5][3]*Pow(veh_class_mpgs[6][3] + 1, period - 11)
			fy_ClassC_MPG = veh_class_mpgs[5][4]*Pow(veh_class_mpgs[6][4] + 1, period - 11)
			fy_ClassD_MPG = veh_class_mpgs[5][5]*Pow(veh_class_mpgs[6][5] + 1, period - 11)
			fy_ClassE_MPG = veh_class_mpgs[5][6]*Pow(veh_class_mpgs[6][6] + 1, period - 11)
			fy_ClassF_MPG = veh_class_mpgs[5][7]*Pow(veh_class_mpgs[6][7] + 1, period - 11)
			fy_ClassG_MPG = veh_class_mpgs[5][8]*Pow(veh_class_mpgs[6][8] + 1, period - 11)

			Fuel_Used = agg_Truck_VMTs/fy_TRUCK_MPG + agg_PassCar_A_VMTs/fy_ClassA_MPG + agg_PassCar_B_VMTs/fy_ClassB_MPG + agg_PassCar_C_VMTs/fy_ClassC_MPG + agg_PassCar_D_VMTs/fy_ClassD_MPG + agg_PassCar_E_VMTs/fy_ClassE_MPG + agg_PassCar_F_VMTs/fy_ClassF_MPG

			//Open the Vehicle Class Emissions Table and read its fields into vectors
			veh_class_co2_table = input_dir + "\\CO2EmissionsbyClass_AllYears.bin"
			veh_class_co2_vw = OpenTable("Veh_Class_CO2", "FFB", {veh_class_co2_table},)
			veh_class_co2_fields = GetTableStructure(veh_class_co2_vw)
			veh_class_co2 = GetDataVectors(veh_class_co2_vw + "|", {veh_class_co2_fields[2][1],veh_class_co2_fields[3][1],veh_class_co2_fields[4][1],veh_class_co2_fields[5][1]},)

			fy_TRUCK_co2 = veh_class_co2[3][1]*Pow(veh_class_co2[4][1] + 1, period - 11)
			fy_ClassA_co2 = veh_class_co2[3][2]*Pow(veh_class_co2[4][2] + 1, period - 11)
			fy_ClassB_co2 = veh_class_co2[3][3]*Pow(veh_class_co2[4][3] + 1, period - 11)
			fy_ClassC_co2 = veh_class_co2[3][4]*Pow(veh_class_co2[4][4] + 1, period - 11)
			fy_ClassD_co2 = veh_class_co2[3][5]*Pow(veh_class_co2[4][5] + 1, period - 11)
			fy_ClassE_co2 = veh_class_co2[3][6]*Pow(veh_class_co2[4][6] + 1, period - 11)
			fy_ClassF_co2 = veh_class_co2[3][7]*Pow(veh_class_co2[4][7] + 1, period - 11)
			fy_ClassG_co2 = veh_class_co2[3][8]*Pow(veh_class_co2[4][8] + 1, period - 11)

			Tons_Carbon  = (agg_Truck_VMTs*fy_TRUCK_co2 + agg_PassCar_A_VMTs*fy_ClassA_co2 + agg_PassCar_B_VMTs*fy_ClassB_co2 + agg_PassCar_C_VMTs*fy_ClassC_co2 + agg_PassCar_D_VMTs*fy_ClassD_co2 + agg_PassCar_E_VMTs*fy_ClassE_co2 + agg_PassCar_F_VMTs*fy_ClassF_co2)/1000000

			total_fuel_used = VectorStatistic(Fuel_Used, "Sum", )
			total_carbon_emissions = VectorStatistic(Tons_Carbon, "Sum", )

			// // //Create and populate the VMT Outputs table
			VMT_out = CreateTable("VMT in Towns", fy_outpath + "\\VMTinTowns" + fy_str + ".bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"},{"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"},{"VMT_Class_C", "Real", 16, 0, "No"},{"VMT_Class_D", "Real", 16, 0, "No"},{"VMT_Class_E", "Real", 16, 0, "No"},{"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			AddRecords("VMT in Towns", , , {{"Empty Records", town_length}})
			SetDataVectors("VMT in Towns|", {{"Town", unique_towns}, {"VMT_Truck", agg_Truck_VMTs}, {"VMT_Class_A", agg_PassCar_A_VMTs}, {"VMT_Class_B", agg_PassCar_B_VMTs}, {"VMT_Class_C", agg_PassCar_C_VMTs}, {"VMT_Class_D", agg_PassCar_D_VMTs}, {"VMT_Class_E", agg_PassCar_E_VMTs}, {"VMT_Class_F", agg_PassCar_F_VMTs}, {"VMT_Class_G", agg_PassCar_G_VMTs}, {"Ge Fuel Used (gal)", Fuel_Used}, {"Carbon Emissions (mT)", Tons_Carbon}}, )
			AddRecord("VMT in Towns", {{"Town", "All"}, {"VMT_Truck", VectorStatistic(agg_Truck_VMTs, "Sum", )}, {"VMT_Class_A", VectorStatistic(agg_PassCar_A_VMTs, "Sum", )}, {"VMT_Class_B", VectorStatistic(agg_PassCar_B_VMTs, "Sum", )}, {"VMT_Class_C", VectorStatistic(agg_PassCar_C_VMTs, "Sum", )}, {"VMT_Class_D",VectorStatistic(agg_PassCar_D_VMTs, "Sum", )}, {"VMT_Class_E", VectorStatistic(agg_PassCar_E_VMTs, "Sum", )}, {"VMT_Class_F", VectorStatistic(agg_PassCar_F_VMTs, "Sum", )}, {"VMT_Class_G", VectorStatistic(agg_PassCar_G_VMTs, "Sum", )}, {"Ge Fuel Used (gal)", total_fuel_used}, {"Carbon Emissions (mT)", total_carbon_emissions}})

			//The second table is for VMT that occurred by origin town
			//Calculate shortest paths in miles
			Opts = null
			Opts.Input.Network = fynet
			Opts.Input.[Origin Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Origin Set", "Select * where Centroid = 1"}
			Opts.Input.[Destination Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Destination Set", "Select * where Centroid = 1"}
			Opts.Input.[Via Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes"}
			Opts.Field.Minimize = "Length"
			Opts.Field.Nodes = "[VT Region Nodes].ID"
			Opts.Flag = {}
			Opts.Output.[Output Matrix].Label = "Shortest Path"
			Opts.Output.[Output Matrix].Compression = 1
			Opts.Output.[Output Matrix].[File Name] = fy_outpath + "\\SPMAT-Length" + fy_str + ".mtx"
			ret_value_spmat = RunMacro("TCB Run Procedure", "TCSPMAT", Opts, &Ret)

			//Make a new index back to the TAZ IDs
			sp_length_mat_path = fy_outpath + "\\SPMAT-Length" + fy_str + ".mtx"

			Opts = null
			Opts.Input.[Current Matrix] = sp_length_mat_path
			Opts.Input.[Index Type] = "Both"
			Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
			Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
			Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
			Opts.Output.[New Index] = "TAZ IDs"
			ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

			//New index back to Towns
			Opts = null
			Opts.Input.[Current Matrix] = sp_length_mat_path
			Opts.Input.[Index Type] = "Both"
			Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
			Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
			Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "Town"}
			Opts.Output.[New Index] = "Town IDs"
			ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)

			//Make new cores in it for the VMT
			Opts = null
			Opts.Input.[Input Matrix] = sp_length_mat_path
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_A"
			ret_value_nc10 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_B"
			ret_value_nc11 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_C"
			ret_value_nc12 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_D"
			ret_value_nc13 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_E"
			ret_value_nc14 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_F"
			ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "PassCar_VMT_G"
			ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)	
			Opts.Input.[New Core] = null
			Opts.Input.[New Core] = "TRUCK_VMT"
			ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)	

			//Get currencies on the new SP length matrix and the trip matrix
			sp_length_taz_mc1 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "Length", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc2 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_A", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc3 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_B", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc4 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_C", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc5 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_D", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc6 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_E", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc7 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_F", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc8 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "PassCar_VMT_G", "TAZ IDs", "TAZ IDs")
			sp_length_taz_mc9 = RunMacro("TCB Create Matrix Currency", sp_length_mat_path, "TRUCK_VMT", "TAZ IDs", "TAZ IDs")
			tazid_mc_array = CreateMatrixCurrencies(gravity_out, "TAZ IDs", "TAZ IDs",)

			//Multiply the SP matrix by the vehicle trip matrices
			sp_length_taz_mc2 := tazid_mc_array.[PassCar_VTs_A]*sp_length_taz_mc1
			sp_length_taz_mc3 := tazid_mc_array.[PassCar_VTs_B]*sp_length_taz_mc1
			sp_length_taz_mc4 := tazid_mc_array.[PassCar_VTs_C]*sp_length_taz_mc1
			sp_length_taz_mc5 := tazid_mc_array.[PassCar_VTs_D]*sp_length_taz_mc1
			sp_length_taz_mc6 := tazid_mc_array.[PassCar_VTs_E]*sp_length_taz_mc1
			sp_length_taz_mc7 := tazid_mc_array.[PassCar_VTs_F]*sp_length_taz_mc1
			sp_length_taz_mc8 := tazid_mc_array.[PassCar_VTs_G]*sp_length_taz_mc1
			sp_length_taz_mc9 := tazid_mc_array.[TRUCK_VTs]*sp_length_taz_mc1

			Opts = null
			Opts.Input.[Matrix Currency] = {sp_length_mat_path, "PassCar_VMT_G", "Origin", "Destination"}
			Opts.Input.[Aggregation View] = {new_path + "\\GIS Files\\Model_ARN2.DBD|VT Region Nodes", "VT Region Nodes"}
			Opts.Global.[Row Names] = {"[VT Region Nodes].ID", "[VT Region Nodes].Town"}
			Opts.Global.[Column Names] = {"[VT Region Nodes].ID", "[VT Region Nodes].Town"}
			Opts.Global.Cores = {"PassCar_VMT_A", "PassCar_VMT_B", "PassCar_VMT_C", "PassCar_VMT_D", "PassCar_VMT_E", "PassCar_VMT_F", "PassCar_VMT_G", "TRUCK_VMT"}
			Opts.Output.[Aggregated Matrix].Label = "Aggregated Matrix"
			Opts.Output.[Aggregated Matrix].Type = "float"
			Opts.Output.[Aggregated Matrix].Compression = 1
			Opts.Output.[Aggregated Matrix].[File Name] = fy_outpath + "\\AggregatedbyTown.MTX"
			Opts.Output.[Aggregated Matrix].Aggregation = "Sum"
			Opts.Output.[Aggregated Matrix].Cores = {"PassCar_VMT_A", "PassCar_VMT_B", "PassCar_VMT_C", "PassCar_VMT_D", "PassCar_VMT_E", "PassCar_VMT_F", "PassCar_VMT_G", "TRUCK_VMT"}

			ret_ok = RunMacro("TCB Run Operation", "Aggregate Matrix", Opts, &Ret)

			//Open the aggregated matrix and get its currencies
			sp_length_town_mc1 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_A", "Row_Town", "Col_Town")
			sp_length_town_mc2 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_B", "Row_Town", "Col_Town")
			sp_length_town_mc3 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_C", "Row_Town", "Col_Town")
			sp_length_town_mc4 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_D", "Row_Town", "Col_Town")
			sp_length_town_mc5 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_E", "Row_Town", "Col_Town")
			sp_length_town_mc6 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_F", "Row_Town", "Col_Town")
			sp_length_town_mc7 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of PassCar_VMT_G", "Row_Town", "Col_Town")
			sp_length_town_mc8 = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\AggregatedbyTown.mtx", "Sum of TRUCK_VMT", "Row_Town", "Col_Town")

			//Sum the town-origin VMT matrices by row to get array of sums by town
			town_origin_VMT_A = GetMatrixMarginals(sp_length_town_mc1, "Sum", "row")
			town_origin_VMT_B = GetMatrixMarginals(sp_length_town_mc2, "Sum", "row")
			town_origin_VMT_C = GetMatrixMarginals(sp_length_town_mc3, "Sum", "row")
			town_origin_VMT_D = GetMatrixMarginals(sp_length_town_mc4, "Sum", "row")
			town_origin_VMT_E = GetMatrixMarginals(sp_length_town_mc5, "Sum", "row")
			town_origin_VMT_F = GetMatrixMarginals(sp_length_town_mc6, "Sum", "row")
			town_origin_VMT_G = GetMatrixMarginals(sp_length_town_mc7, "Sum", "row")
			town_origin_VMT_Truck = GetMatrixMarginals(sp_length_town_mc8, "Sum", "row")
			m = OpenMatrix(fy_outpath + "\\AggregatedbyTown.MTX", )
			town_origin_IDs = GetMatrixIndexIDs(m, "Row_Town")

			vmt_tabl_length = town_origin_VMT_Truck.length

			//Get origin town names
			taz_layer_info = GetLayerInfo("Vermont TAZs")
			taz_viewfs = GetFields(taz_layer_info[11], "All")
			taz_view_vecs = GetDataVectors(taz_layer_info[11] + "|", taz_viewfs[1], )
			taz_view_length = taz_view_vecs[1].length

			//Loop through the town codes and names to fill a new array with names
			dim town_origin_names[vmt_tabl_length]
			dim curr_codes[taz_view_length]
			dim curr_names[taz_view_length]
			curr_codes = V2A(taz_view_vecs[6])
			curr_names = V2A(taz_view_vecs[7])

			for z = 1 to vmt_tabl_length do
				for q = 1 to taz_view_length do
					if curr_codes[q] = town_origin_IDs[z] then do
						town_origin_names[z] = curr_names[q]
						end
					end
				end

			//Make a table of origin towns, VMT by vehicle class, gasoline used, and carbon emitted, and fill it with the arrays above
			dim Fuel_Used_to[vmt_tabl_length]
			dim Tons_Carbon_to[vmt_tabl_length]

			//Calculate fuel used (only for classes A thru F)
			for x = 1 to vmt_tabl_length do
				Fuel_Used_to[x] = town_origin_VMT_Truck[x]/veh_class_mpgs[3][1] + town_origin_VMT_A[x]/veh_class_mpgs[3][2] + town_origin_VMT_B[x]/veh_class_mpgs[3][3] + town_origin_VMT_C[x]/veh_class_mpgs[3][4] + town_origin_VMT_D[x]/veh_class_mpgs[3][5] + town_origin_VMT_E[x]/veh_class_mpgs[3][6] + town_origin_VMT_F[x]/veh_class_mpgs[3][7]
				end

			//Calculate carbon emitted (only for classes A thru F)
			for y = 1 to vmt_tabl_length do
				Tons_Carbon_to[y] = (town_origin_VMT_Truck[y]*veh_class_co2[1][1] + town_origin_VMT_A[y]*veh_class_co2[1][2] + town_origin_VMT_B[y]*veh_class_co2[1][3] + town_origin_VMT_C[y]*veh_class_co2[1][4] + town_origin_VMT_D[y]*veh_class_co2[1][5] + town_origin_VMT_E[y]*veh_class_co2[1][6] + town_origin_VMT_F[y]*veh_class_co2[1][7])/1000000
				end

			VMT_to_out = CreateTable("VMT by Towns", fy_outpath + "\\VMTbyTowns" + fy_str + ".bin", "FFB", {{"Town", "String", 32, null, "No"}, {"VMT_Truck", "Real", 16, 0, "No"}, {"VMT_Class_A", "Real", 16, 0, "No"}, {"VMT_Class_B", "Real", 16, 0, "No"}, {"VMT_Class_C", "Real", 16, 0, "No"}, {"VMT_Class_D", "Real", 16, 0, "No"}, {"VMT_Class_E", "Real", 16, 0, "No"}, {"VMT_Class_F", "Real", 16, 0, "No"}, {"VMT_Class_G", "Real", 16, 0, "No"}, {"Ge Fuel Used (gal)", "Real", 24, 0, "No"}, {"Carbon Emissions (mT)", "Real", 24, 0, "No"}})
			AddRecords("VMT by Towns", , , {{"Empty Records", vmt_tabl_length}})
			SetDataVectors("VMT by Towns|", {{"Town", A2V(town_origin_names)}, {"VMT_Truck", A2V(town_origin_VMT_Truck)}, {"VMT_Class_A", A2V(town_origin_VMT_A)}, {"VMT_Class_B", A2V(town_origin_VMT_B)}, {"VMT_Class_C", A2V(town_origin_VMT_C)}, {"VMT_Class_D", A2V(town_origin_VMT_D)}, {"VMT_Class_E", A2V(town_origin_VMT_E)}, {"VMT_Class_F", A2V(town_origin_VMT_F)}, {"VMT_Class_G", A2V(town_origin_VMT_G)}, {"Ge Fuel Used (gal)", A2V(Fuel_Used_to)}, {"Carbon Emissions (mT)", A2V(Tons_Carbon_to)}}, )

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