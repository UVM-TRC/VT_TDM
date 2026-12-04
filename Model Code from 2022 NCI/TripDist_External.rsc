Macro "BackHomePTstoVTs" (out_path, vtm_map, voef_table, forecast, period)

	RunMacro("TCB Init")
	
	om6 = OpenMap(vtm_map, { })
	
	//Open the Occupancy Rates & External Fractions Table and read its elements into vectors
	voef_view = OpenTable("OccRates_ExtFracts", "FFB", {voef_table},)
	voef_table_fields = GetTableStructure(voef_view)
	occRates1 = GetDataVector(voef_view + "|", voef_table_fields[2][1],)
	occRates2 = GetDataVector(voef_view + "|", voef_table_fields[3][1],)
	occRates3 = GetDataVector(voef_view + "|", voef_table_fields[4][1],)
	occRates4 = GetDataVector(voef_view + "|", voef_table_fields[5][1],)
	occRates5 = GetDataVector(voef_view + "|", voef_table_fields[6][1],)
    
	occRates = {occRates1[1],occRates1[2],occRates1[3],occRates1[4],occRates2[1],occRates2[2],occRates2[3],occRates2[4],occRates3[1],occRates3[2],occRates3[3],occRates3[4],occRates4[1],occRates4[2],occRates4[3],occRates4[4],occRates5[1],occRates5[2],occRates5[3],occRates5[4]}
    
    extfract = {occRates1[5],occRates1[6],occRates2[5],occRates2[6],occRates3[5],occRates3[6],occRates4[5],occRates4[6],occRates5[5],occRates5[6],occRates1[7],occRates2[7],occRates3[7],occRates4[7],occRates5[7]}

	if forecast = 0 then do
	
		//Make indices for Gravity_Raw for internal, external, and all TAZs

		taz_layer_info = GetLayerInfo("Vermont TAZs")
        link_layer_info = GetLayerInfo("VT Region Links")
        
        Opts = null
		Opts.Input.[Current Matrix] = out_path + "\\Gravity_Raw.mtx"
		Opts.Input.[Index Type] = "Both"
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "TAZ IDs"
		ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
        
		Opts.Input.[View Set] = null
        Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Internal", "Select * where [TAZ_ID] < 930"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "Internal TAZ IDs"
		ret_value_ind2 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
        
        Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Internal", "Select * where [TAZ_ID] >= 930"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "External TAZ IDs"
		ret_value_ind3 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		//Add additional cores to Gravity_Raw to hold VTs

		Opts = null
		Opts.Input.[Input Matrix] = out_path + "\\Gravity_Raw.mtx"

		Opts.Input.[New Core] = "HBW_SD_VTs"
		ret_value_nc1 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "HBSHOP_SD_VTs"
		ret_value_nc2 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "HBO_SD_VTs"
		ret_value_nc3 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "NHB_SD_VTs"
		ret_value_nc4 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		
		Opts.Input.[New Core] = "HBW_LD_VTs"
		ret_value_nc5 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "HBSHOP_LD_VTs"
		ret_value_nc6 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "HBO_LD_VTs"
		ret_value_nc7 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "NHB_LD_VTs"
		ret_value_nc8 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "TRUCK_VTs"
		ret_value_nc9 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs"
		ret_value_nc10 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		//Establish currencies for all of the matrices to do math
		hbw_sd_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "HBW_SD", "TAZ IDs", "TAZ IDs")
		hbshop_sd_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "HBSHOP_SD", "TAZ IDs", "TAZ IDs")
		hbo_sd_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "HBO_SD", "TAZ IDs", "TAZ IDs")
		nhb_sd_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "NHB_SD", "TAZ IDs", "TAZ IDs")
		hbw_ld_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "HBW_LD", "TAZ IDs", "TAZ IDs")
		hbshop_ld_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "HBSHOP_LD", "TAZ IDs", "TAZ IDs")
		hbo_ld_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "HBO_LD", "TAZ IDs", "TAZ IDs")
		nhb_ld_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "NHB_LD", "TAZ IDs", "TAZ IDs")
		truck_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "TRUCK", "TAZ IDs", "TAZ IDs")
        hbo_ldef_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "HBO_EF", "TAZ IDs", "TAZ IDs")
        nhb_ldef_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "NHB_EF", "TAZ IDs", "TAZ IDs")
        truck_ef_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Gravity_Raw.mtx", "TRUCK_EF", "TAZ IDs", "TAZ IDs")

		//Add the external far trips back into the long distance cores
        hbo_ld_mc := hbo_ld_mc + hbo_ldef_mc
		nhb_ld_mc := nhb_ld_mc + nhb_ldef_mc
        truck_mc := truck_mc + truck_ef_mc
        
        //Get a handle on the Gravity output matrix
		gravity_out = OpenMatrix(out_path + "\\Gravity_Raw.mtx", )

		//Get the transpose of each of the home-based trip matrices
		gravity_trans = TransposeMatrix(gravity_out, {{"Subset",{1,2,3,4,5,6,7,8,9,10,11,12}},{"File Name", out_path + "\\Transpose.mtx"}, {"Label", "Matrix Transpose"},,,,,})

        //Establish currencies for the transpose matrices to do math
		hbw_sd_trans_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Transpose.mtx", "HBW_SD", "TAZ IDs", "TAZ IDs")
		hbshop_sd_trans_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Transpose.mtx", "HBSHOP_SD", "TAZ IDs", "TAZ IDs")
		hbo_sd_trans_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Transpose.mtx", "HBO_SD", "TAZ IDs", "TAZ IDs")
		nhb_sd_trans_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Transpose.mtx", "NHB_SD", "TAZ IDs", "TAZ IDs")
		hbw_ld_trans_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Transpose.mtx", "HBW_LD", "TAZ IDs", "TAZ IDs")
		hbshop_ld_trans_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Transpose.mtx", "HBSHOP_LD", "TAZ IDs", "TAZ IDs")
		hbo_ld_trans_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Transpose.mtx", "HBO_LD", "TAZ IDs", "TAZ IDs")
		nhb_ld_trans_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Transpose.mtx", "NHB_LD", "TAZ IDs", "TAZ IDs")
		truck_trans_mc = RunMacro("TCB Create Matrix Currency", out_path + "\\Transpose.mtx", "TRUCK", "TAZ IDs", "TAZ IDs")
        
        //Make trip matrices symmetric
		hbw_sd_mc := (hbw_sd_mc + hbw_sd_trans_mc)/2
		hbshop_sd_mc := (hbshop_sd_mc + hbshop_sd_trans_mc)/2
		hbo_sd_mc := (hbo_sd_mc + hbo_sd_trans_mc)/2
		nhb_sd_mc := (nhb_sd_mc + nhb_sd_trans_mc)/2
		hbw_ld_mc := (hbw_ld_mc + hbw_ld_trans_mc)/2
		hbshop_ld_mc := (hbshop_ld_mc + hbshop_ld_trans_mc)/2
		hbo_ld_mc := (hbo_ld_mc + hbo_ld_trans_mc)/2
		nhb_ld_mc := (nhb_ld_mc + nhb_ld_trans_mc)/2
		truck_mc := (truck_mc + truck_trans_mc)/2

		//Convert PTs to VTs
		int_mc_array = CreateMatrixCurrencies(gravity_out, "Internal TAZ IDs", "Internal TAZ IDs",)
		ext_origin_mc_array = CreateMatrixCurrencies(gravity_out, "External TAZ IDs", "TAZ IDs",)
		ext_dest_mc_array = CreateMatrixCurrencies(gravity_out, "TAZ IDs", "External TAZ IDs",)
		tazid_mc_array = CreateMatrixCurrencies(gravity_out, "TAZ IDs", "TAZ IDs",)

		//Take the inverse of the occRates array, since only multiplication can be used in matrix math

		vec_occRates = ArrayToVector(occRates,)

		inv_occRates = 1/vec_occRates

		//Then perform the matrix math to find the vehicle-trip totals for the new cores
		
		//Order in the occRates array: HBW_SD_Int, HBW_SD_Ext, HBW_LD_Int, HBW_LD_Ext, HBSHOP_SD_Int, HBSHOP_SD_Ext, HBSHOP_LD_Int, HBSHOP_LD_Ext, HBO_SD_Int, HBO_SD_Ext, HBO_LD_Int, HBO_LD_Ext, NHB_SD_Int, NHB_SD_Ext, NHB_LD_Int, NHB_LD_Ext, TRUCK (all 4 classifications)

		int_mc_array.[HBW_SD_VTs] := inv_occRates[1]*int_mc_array.[HBW_SD]
		int_mc_array.[HBSHOP_SD_VTs] := inv_occRates[5]*int_mc_array.[HBSHOP_SD]
		int_mc_array.[HBO_SD_VTs] := inv_occRates[9]*int_mc_array.[HBO_SD]
		int_mc_array.[NHB_SD_VTs] := inv_occRates[13]*int_mc_array.[NHB_SD]
		int_mc_array.[TRUCK_VTs] := inv_occRates[17]*int_mc_array.[TRUCK]
		ext_origin_mc_array.[HBW_SD_VTs] := inv_occRates[2]*ext_origin_mc_array.[HBW_SD]
		ext_origin_mc_array.[HBSHOP_SD_VTs] := inv_occRates[6]*ext_origin_mc_array.[HBSHOP_SD]
		ext_origin_mc_array.[HBO_SD_VTs] := inv_occRates[10]*ext_origin_mc_array.[HBO_SD]
		ext_origin_mc_array.[NHB_SD_VTs] := inv_occRates[14]*ext_origin_mc_array.[NHB_SD]
		ext_origin_mc_array.[TRUCK_VTs] := inv_occRates[18]*ext_origin_mc_array.[TRUCK]
		ext_dest_mc_array.[HBW_SD_VTs] := inv_occRates[2]*ext_dest_mc_array.[HBW_SD]
		ext_dest_mc_array.[HBSHOP_SD_VTs] := inv_occRates[6]*ext_dest_mc_array.[HBSHOP_SD]
		ext_dest_mc_array.[HBO_SD_VTs] := inv_occRates[10]*ext_dest_mc_array.[HBO_SD]
		ext_dest_mc_array.[NHB_SD_VTs] := inv_occRates[14]*ext_dest_mc_array.[NHB_SD]
		int_mc_array.[HBW_LD_VTs] := inv_occRates[3]*int_mc_array.[HBW_LD]
		int_mc_array.[HBSHOP_LD_VTs] := inv_occRates[7]*int_mc_array.[HBSHOP_LD]
		int_mc_array.[HBO_LD_VTs] := inv_occRates[11]*int_mc_array.[HBO_LD]
		int_mc_array.[NHB_LD_VTs] := inv_occRates[15]*int_mc_array.[NHB_LD]
		int_mc_array.[TRUCK_VTs] := inv_occRates[19]*int_mc_array.[TRUCK]
		ext_origin_mc_array.[HBW_LD_VTs] := inv_occRates[4]*ext_origin_mc_array.[HBW_LD]
		ext_origin_mc_array.[HBSHOP_LD_VTs] := inv_occRates[8]*ext_origin_mc_array.[HBSHOP_LD]
		ext_origin_mc_array.[HBO_LD_VTs] := inv_occRates[12]*ext_origin_mc_array.[HBO_LD]
		ext_origin_mc_array.[NHB_LD_VTs] := inv_occRates[16]*ext_origin_mc_array.[NHB_LD]
		ext_origin_mc_array.[TRUCK_VTs] := inv_occRates[20]*ext_origin_mc_array.[TRUCK]
		ext_dest_mc_array.[HBW_LD_VTs] := inv_occRates[4]*ext_dest_mc_array.[HBW_LD]
		ext_dest_mc_array.[HBSHOP_LD_VTs] := inv_occRates[8]*ext_dest_mc_array.[HBSHOP_LD]
		ext_dest_mc_array.[HBO_LD_VTs] := inv_occRates[12]*ext_dest_mc_array.[HBO_LD]
		ext_dest_mc_array.[NHB_LD_VTs] := inv_occRates[16]*ext_dest_mc_array.[NHB_LD]
		ext_dest_mc_array.[TRUCK_VTs] := inv_occRates[20]*ext_dest_mc_array.[TRUCK]
		tazid_mc_array.[PassCar_VTs] := tazid_mc_array.[HBW_SD_VTs] + tazid_mc_array.[HBSHOP_SD_VTs] + tazid_mc_array.[HBO_SD_VTs] + tazid_mc_array.[NHB_SD_VTs] + tazid_mc_array.[HBW_LD_VTs] + tazid_mc_array.[HBSHOP_LD_VTs] + tazid_mc_array.[HBO_LD_VTs] + tazid_mc_array.[NHB_LD_VTs]
		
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
		
		//Make indices for Gravity_Raw for internal, external, and all TAZs

		taz_layer_info = GetLayerInfo("Vermont TAZs")
        
        link_layer_info = GetLayerInfo("VT Region Links")
        
        Opts = null
		Opts.Input.[Current Matrix] = fy_outpath + "\\Gravity_RawFY.mtx"
		Opts.Input.[Index Type] = "Both"
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Centroids", "Select * where Centroid = 1"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "TAZ IDs"
		ret_value_ind1 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
        
		Opts.Input.[View Set] = null
        Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Internal", "Select * where [TAZ_ID] < 930"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "Internal TAZ IDs"
		ret_value_ind2 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
        
        Opts.Input.[View Set] = null
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "Internal", "Select * where [TAZ_ID] >= 930"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "External TAZ IDs"
		ret_value_ind3 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		//Add new matrix cores to calculate VTs

		Opts = null
		Opts.Input.[Input Matrix] = fy_outpath + "\\Gravity_RawFY.mtx"

		Opts.Input.[New Core] = "HBW_SD_VTs"
		ret_value_nc1 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "HBSHOP_SD_VTs"
		ret_value_nc2 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "HBO_SD_VTs"
		ret_value_nc3 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "NHB_SD_VTs"
		ret_value_nc4 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		
		Opts.Input.[New Core] = "HBW_LD_VTs"
		ret_value_nc5 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "HBSHOP_LD_VTs"
		ret_value_nc6 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "HBO_LD_VTs"
		ret_value_nc7 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "NHB_LD_VTs"
		ret_value_nc8 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "TRUCK_VTs"
		ret_value_nc5 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs"
		ret_value_nc6 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		//Establish currencies for all of the existing matrices to do math
		hbw_sd_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "HBW_SD", "TAZ IDs", "TAZ IDs")
		hbshop_sd_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "HBSHOP_SD", "TAZ IDs", "TAZ IDs")
		hbo_sd_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "HBO_SD", "TAZ IDs", "TAZ IDs")
		nhb_sd_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "NHB_SD", "TAZ IDs", "TAZ IDs")
		hbw_ld_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "HBW_LD", "TAZ IDs", "TAZ IDs")
		hbshop_ld_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "HBSHOP_LD", "TAZ IDs", "TAZ IDs")
		hbo_ld_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "HBO_LD", "TAZ IDs", "TAZ IDs")
		nhb_ld_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "NHB_LD", "TAZ IDs", "TAZ IDs")
		truck_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "TRUCK", "TAZ IDs", "TAZ IDs")
        hbo_ldef_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "HBO_EF", "TAZ IDs", "TAZ IDs")
        nhb_ldef_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "NHB_EF", "TAZ IDs", "TAZ IDs")
        truck_ef_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_RawFY.mtx", "TRUCK_EF", "TAZ IDs", "TAZ IDs")

		//Add the external far trips back into the long distance cores
        hbo_ld_mc := hbo_ld_mc + hbo_ldef_mc
		nhb_ld_mc := nhb_ld_mc + nhb_ldef_mc
        truck_mc := truck_mc + truck_ef_mc
        
        //Get a handle on the Gravity output matrix
		gravity_out = OpenMatrix(fy_outpath + "\\Gravity_RawFY.mtx", )

		//Get the transpose of each of the trip matrices
		gravity_trans = TransposeMatrix(gravity_out, {{"Subset",{1,2,3,4,5,6,7,8,9,10,11,12}},{"File Name", fy_outpath + "\\TransposeFY.mtx"}, {"Label", "Matrix Transpose"},,,,,})
        
        //Get the transpose currencies to do math
		hbw_sd_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\TransposeFY.mtx", "HBW_SD", "TAZ IDs", "TAZ IDs")
		hbshop_sd_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\TransposeFY.mtx", "HBSHOP_SD", "TAZ IDs", "TAZ IDs")
		hbo_sd_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\TransposeFY.mtx", "HBO_SD", "TAZ IDs", "TAZ IDs")
		nhb_sd_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\TransposeFY.mtx", "NHB_SD", "TAZ IDs", "TAZ IDs")
		hbw_ld_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\TransposeFY.mtx", "HBW_LD", "TAZ IDs", "TAZ IDs")
		hbshop_ld_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\TransposeFY.mtx", "HBSHOP_LD", "TAZ IDs", "TAZ IDs")
		hbo_ld_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\TransposeFY.mtx", "HBO_LD", "TAZ IDs", "TAZ IDs")
		nhb_ld_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\TransposeFY.mtx", "NHB_LD", "TAZ IDs", "TAZ IDs")
		truck_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\TransposeFY.mtx", "TRUCK", "TAZ IDs", "TAZ IDs")

		//Establish return-home for all trip purposes
		hbw_sd_mc := (hbw_sd_mc + hbw_sd_trans_mc)/2
		hbshop_sd_mc := (hbshop_sd_mc + hbshop_sd_trans_mc)/2
		hbo_sd_mc := (hbo_sd_mc + hbo_sd_trans_mc)/2
		nhb_sd_mc := (nhb_sd_mc + nhb_sd_trans_mc)/2
		hbw_ld_mc := (hbw_ld_mc + hbw_ld_trans_mc)/2
		hbshop_ld_mc := (hbshop_ld_mc + hbshop_ld_trans_mc)/2
		hbo_ld_mc := (hbo_ld_mc + hbo_ld_trans_mc)/2
		nhb_ld_mc := (nhb_ld_mc + nhb_ld_trans_mc)/2
		truck_mc := (truck_mc + truck_trans_mc)/2

		//Convert PTs to VTs
		int_mc_array = CreateMatrixCurrencies(gravity_out, "Internal TAZ IDs", "Internal TAZ IDs",)
		ext_origin_mc_array = CreateMatrixCurrencies(gravity_out, "External TAZ IDs", "TAZ IDs",)
		ext_dest_mc_array = CreateMatrixCurrencies(gravity_out, "TAZ IDs", "External TAZ IDs",)
		tazid_mc_array = CreateMatrixCurrencies(gravity_out, "TAZ IDs", "TAZ IDs",)

		//Take the inverse of the occRates array, since only multiplication can be used in matrix math
		vec_occRates = ArrayToVector(occRates,)
		inv_occRates = 1/vec_occRates

		//Then perform the matrix math to find the vehicle-trip totals for the new cores
		int_mc_array.[HBW_SD_VTs] := inv_occRates[1]*int_mc_array.[HBW_SD]
		int_mc_array.[HBSHOP_SD_VTs] := inv_occRates[5]*int_mc_array.[HBSHOP_SD]
		int_mc_array.[HBO_SD_VTs] := inv_occRates[9]*int_mc_array.[HBO_SD]
		int_mc_array.[NHB_SD_VTs] := inv_occRates[13]*int_mc_array.[NHB_SD]
		int_mc_array.[TRUCK_VTs] := inv_occRates[17]*int_mc_array.[TRUCK]
		ext_origin_mc_array.[HBW_SD_VTs] := inv_occRates[2]*ext_origin_mc_array.[HBW_SD]
		ext_origin_mc_array.[HBSHOP_SD_VTs] := inv_occRates[6]*ext_origin_mc_array.[HBSHOP_SD]
		ext_origin_mc_array.[HBO_SD_VTs] := inv_occRates[10]*ext_origin_mc_array.[HBO_SD]
		ext_origin_mc_array.[NHB_SD_VTs] := inv_occRates[14]*ext_origin_mc_array.[NHB_SD]
		ext_origin_mc_array.[TRUCK_VTs] := inv_occRates[18]*ext_origin_mc_array.[TRUCK]
		ext_dest_mc_array.[HBW_SD_VTs] := inv_occRates[2]*ext_dest_mc_array.[HBW_SD]
		ext_dest_mc_array.[HBSHOP_SD_VTs] := inv_occRates[6]*ext_dest_mc_array.[HBSHOP_SD]
		ext_dest_mc_array.[HBO_SD_VTs] := inv_occRates[10]*ext_dest_mc_array.[HBO_SD]
		ext_dest_mc_array.[NHB_SD_VTs] := inv_occRates[14]*ext_dest_mc_array.[NHB_SD]
		int_mc_array.[HBW_LD_VTs] := inv_occRates[3]*int_mc_array.[HBW_LD]
		int_mc_array.[HBSHOP_LD_VTs] := inv_occRates[7]*int_mc_array.[HBSHOP_LD]
		int_mc_array.[HBO_LD_VTs] := inv_occRates[11]*int_mc_array.[HBO_LD]
		int_mc_array.[NHB_LD_VTs] := inv_occRates[15]*int_mc_array.[NHB_LD]
		int_mc_array.[TRUCK_VTs] := inv_occRates[19]*int_mc_array.[TRUCK]
		ext_origin_mc_array.[HBW_LD_VTs] := inv_occRates[4]*ext_origin_mc_array.[HBW_LD]
		ext_origin_mc_array.[HBSHOP_LD_VTs] := inv_occRates[8]*ext_origin_mc_array.[HBSHOP_LD]
		ext_origin_mc_array.[HBO_LD_VTs] := inv_occRates[12]*ext_origin_mc_array.[HBO_LD]
		ext_origin_mc_array.[NHB_LD_VTs] := inv_occRates[16]*ext_origin_mc_array.[NHB_LD]
		ext_origin_mc_array.[TRUCK_VTs] := inv_occRates[20]*ext_origin_mc_array.[TRUCK]
		ext_dest_mc_array.[HBW_LD_VTs] := inv_occRates[4]*ext_dest_mc_array.[HBW_LD]
		ext_dest_mc_array.[HBSHOP_LD_VTs] := inv_occRates[8]*ext_dest_mc_array.[HBSHOP_LD]
		ext_dest_mc_array.[HBO_LD_VTs] := inv_occRates[12]*ext_dest_mc_array.[HBO_LD]
		ext_dest_mc_array.[NHB_LD_VTs] := inv_occRates[16]*ext_dest_mc_array.[NHB_LD]
		ext_dest_mc_array.[TRUCK_VTs] := inv_occRates[20]*ext_dest_mc_array.[TRUCK]
		tazid_mc_array.[PassCar_VTs] := tazid_mc_array.[HBW_SD_VTs] + tazid_mc_array.[HBSHOP_SD_VTs] + tazid_mc_array.[HBO_SD_VTs] + tazid_mc_array.[NHB_SD_VTs] + tazid_mc_array.[HBW_LD_VTs] + tazid_mc_array.[HBSHOP_LD_VTs] + tazid_mc_array.[HBO_LD_VTs] + tazid_mc_array.[NHB_LD_VTs]

		//For special RSG application, get rid of E-E
		//ext_od_mc_array = CreateMatrixCurrencies(gravity_out, "External TAZ IDs", "External TAZ IDs",)
		//ext_od_mc_array.[PassCar_VTs] := 0
		//ext_od_mc_array.[TRUCK_VTs] := 0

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