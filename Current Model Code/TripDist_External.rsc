Macro "BackHomePTstoVTs" (new_path, out_path, vtm_map, voef_table, forecast, period, growth_table, base)

	RunMacro("TCB Init")
	
	om6 = OpenMap(vtm_map, { })

	if forecast = 0 then do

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
	
		//Make indices for Gravity_Raw for internal, external, and all TAZs

		taz_layer_info = GetLayerInfo("Vermont TAZs")
        link_layer_info = GetLayerInfo("VT Region Links")
        
        Opts = null
		if base = 2010 then do 
			Opts.Input.[Current Matrix] = out_path + "\\Base_Year_2010\\Gravity_Raw.mtx"
			end
		else do
			Opts.Input.[Current Matrix] = out_path + "\\Base_Year_Update_2022\\Gravity_Raw.mtx"
			end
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
		Opts.Input.[View Set] = {link_layer_info[10] + "|" + "VT Region Nodes", "VT Region Nodes", "External", "Select * where [TAZ_ID] >= 930"}
		Opts.Input.[Old ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "ID"}
		Opts.Input.[New ID Field] = {link_layer_info[10] + "|" + "VT Region Nodes", "TAZ_ID"}
		Opts.Output.[New Index] = "External TAZ IDs"
		ret_value_ind3 = RunMacro("TCB Run Operation", "Add Matrix Index", Opts)
		
		//Add additional cores to Gravity_Raw to hold VTs

		Opts = null
		if base = 2010 then do
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_2010\\Gravity_Raw.mtx"
			end
		else do
			Opts.Input.[Input Matrix] = out_path + "\\Base_Year_Update_2022\\Gravity_Raw.mtx"
			end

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

		Opts.Input.[New Core] = null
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
		Opts.Input.[New Core] = "PassCar_VTs_A"
		ret_value_nc10 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_B"
		ret_value_nc11 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_C"
		ret_value_nc12 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_D"
		ret_value_nc13 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_E"
		ret_value_nc14 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_F"
		ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_G"
		ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
        Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs"
		ret_value_nc16 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		//Establish currencies for all of the matrices to do math
		if base = 2010 then do
			matrix_ref = out_path + "\\Base_Year_2010\\Gravity_Raw.mtx"
			end
		else do
			matrix_ref = out_path + "\\Base_Year_Update_2022\\Gravity_Raw.mtx"
			end
		hbw_sd_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "HBW_SD", "TAZ IDs", "TAZ IDs")
		hbshop_sd_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "HBSHOP_SD", "TAZ IDs", "TAZ IDs")
		hbo_sd_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "HBO_SD", "TAZ IDs", "TAZ IDs")
		nhb_sd_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "NHB_SD", "TAZ IDs", "TAZ IDs")

		hbw_ld_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "HBW_LD", "TAZ IDs", "TAZ IDs")
		hbshop_ld_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "HBSHOP_LD", "TAZ IDs", "TAZ IDs")
		hbo_ld_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "HBO_LD", "TAZ IDs", "TAZ IDs")
		nhb_ld_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "NHB_LD", "TAZ IDs", "TAZ IDs")

		truck_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "TRUCK", "TAZ IDs", "TAZ IDs")
        hbo_ldef_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "HBO_EF", "TAZ IDs", "TAZ IDs")
        nhb_ldef_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "NHB_EF", "TAZ IDs", "TAZ IDs")
        truck_ef_mc = RunMacro("TCB Create Matrix Currency", matrix_ref, "TRUCK_EF", "TAZ IDs", "TAZ IDs")

		//Add the external far trips back into the long distance cores
        hbo_ld_mc := hbo_ld_mc + hbo_ldef_mc
		nhb_ld_mc := nhb_ld_mc + nhb_ldef_mc
        truck_mc := truck_mc + truck_ef_mc
        
        //Get a handle on the Gravity output matrix
		gravity_out = OpenMatrix(matrix_ref, )

		//Get the transpose of each of the home-based trip matrices
		if base = 2010 then do
			trans_matrix_ref = out_path + "\\Base_Year_2010\\Transpose.mtx"
			end
		else do
			trans_matrix_ref = out_path + "\\Base_Year_Update_2022\\Transpose.mtx"
			end
		gravity_trans = TransposeMatrix(gravity_out, {{"Subset",{1,2,3,4,5,6,7,8,9,10,11,12}},{"File Name", trans_matrix_ref}, {"Label", "Matrix Transpose"},,,,,})

        //Establish currencies for the transpose matrices to do math
		hbw_sd_trans_mc = RunMacro("TCB Create Matrix Currency", trans_matrix_ref, "HBW_SD", "TAZ IDs", "TAZ IDs")
		hbshop_sd_trans_mc = RunMacro("TCB Create Matrix Currency", trans_matrix_ref, "HBSHOP_SD", "TAZ IDs", "TAZ IDs")
		hbo_sd_trans_mc = RunMacro("TCB Create Matrix Currency", trans_matrix_ref, "HBO_SD", "TAZ IDs", "TAZ IDs")
		nhb_sd_trans_mc = RunMacro("TCB Create Matrix Currency", trans_matrix_ref, "NHB_SD", "TAZ IDs", "TAZ IDs")
		hbw_ld_trans_mc = RunMacro("TCB Create Matrix Currency", trans_matrix_ref, "HBW_LD", "TAZ IDs", "TAZ IDs")
		hbshop_ld_trans_mc = RunMacro("TCB Create Matrix Currency", trans_matrix_ref, "HBSHOP_LD", "TAZ IDs", "TAZ IDs")
		hbo_ld_trans_mc = RunMacro("TCB Create Matrix Currency", trans_matrix_ref, "HBO_LD", "TAZ IDs", "TAZ IDs")
		nhb_ld_trans_mc = RunMacro("TCB Create Matrix Currency", trans_matrix_ref, "NHB_LD", "TAZ IDs", "TAZ IDs")
		truck_trans_mc = RunMacro("TCB Create Matrix Currency", trans_matrix_ref, "TRUCK", "TAZ IDs", "TAZ IDs")
        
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
		int_origin_mc_array = CreateMatrixCurrencies(gravity_out, "Internal TAZ IDs", "TAZ IDs",)

		//Use the inverse of the occRates array, since only multiplication can be used in matrix math
		vec_occRates = ArrayToVector(occRates,)
		inv_occRates = 1/vec_occRates

		//Then perform the matrix math to find the vehicle-trip totals for the new cores
		
		//Order in the occRates array: HBW_SD_Int, HBW_SD_Ext, HBW_LD_Int, HBW_LD_Ext, HBSHOP_SD_Int, HBSHOP_SD_Ext, HBSHOP_LD_Int, HBSHOP_LD_Ext, HBO_SD_Int, HBO_SD_Ext, HBO_LD_Int, HBO_LD_Ext, NHB_SD_Int, NHB_SD_Ext, NHB_LD_Int, NHB_LD_Ext, TRUCK (all 4 classifications)

		int_mc_array.[HBW_SD_VTs] := inv_occRates[1]*int_mc_array.[HBW_SD]
		int_mc_array.[HBSHOP_SD_VTs] := inv_occRates[5]*int_mc_array.[HBSHOP_SD]
		int_mc_array.[HBO_SD_VTs] := inv_occRates[9]*int_mc_array.[HBO_SD]
		int_mc_array.[NHB_SD_VTs] := inv_occRates[13]*int_mc_array.[NHB_SD]
		int_mc_array.[HBW_LD_VTs] := inv_occRates[3]*int_mc_array.[HBW_LD]
		int_mc_array.[HBSHOP_LD_VTs] := inv_occRates[7]*int_mc_array.[HBSHOP_LD]
		int_mc_array.[HBO_LD_VTs] := inv_occRates[11]*int_mc_array.[HBO_LD]
		int_mc_array.[NHB_LD_VTs] := inv_occRates[15]*int_mc_array.[NHB_LD]

		int_mc_array.[TRUCK_VTs] := inv_occRates[19]*int_mc_array.[TRUCK]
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

        //Allocate vehicle-trips by purpose to each of the 7 vehicle classes

		//First for Vermonters:
		//Open the internal Vehicle Class Fractions Table and read its fields into vectors
		if base = 2010 then do
			veh_class_frac_table = new_path + "\\Input Files\\VehClassFractions2009.bin"
			end
		else do
			veh_class_frac_table = new_path + "\\Input Files\\VehClassFractions2017.bin"
			end
		veh_class_frac_vw = OpenTable("Veh_Class_Fracts", "FFB", {veh_class_frac_table},)
		veh_class_table_fields = GetTableStructure(veh_class_frac_vw)
		veh_class_fracs = GetDataVectors(veh_class_frac_vw + "|", {veh_class_table_fields[2][1],veh_class_table_fields[3][1],veh_class_table_fields[4][1],veh_class_table_fields[5][1],veh_class_table_fields[6][1],veh_class_table_fields[7][1],veh_class_table_fields[8][1],veh_class_table_fields[9][1]},)

		int_origin_mc_array.[PassCar_VTs_A] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][1] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][1] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][1] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][1] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][1] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][1] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][1] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][1]

        int_origin_mc_array.[PassCar_VTs_B] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][2] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][2] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][2] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][2] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][2] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][2] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][2] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][2]

        int_origin_mc_array.[PassCar_VTs_C] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][3] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][3] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][3] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][3] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][3] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][3] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][3] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][3]

        int_origin_mc_array.[PassCar_VTs_D] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][4] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][4] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][4] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][4] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][4] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][4] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][4] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][4]

        int_origin_mc_array.[PassCar_VTs_E] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][5] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][5] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][5] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][5] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][5] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][5] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][5] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][5]

        int_origin_mc_array.[PassCar_VTs_F] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][6] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][6] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][6] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][6] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][6] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][6] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][6] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][6]

		int_origin_mc_array.[PassCar_VTs_G] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][7] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][7] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][7] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][7] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][7] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][7] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][7] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][7]

		//Then for non-Vermonters:
		//Open the external Vehicle Class Fractions Table and read its fields into vectors
		if base = 2010 then do
			ext_veh_class_frac_table = new_path + "\\Input Files\\HwyShedVCFractions2009.bin"
			end
		else do
			ext_veh_class_frac_table = new_path + "\\Input Files\\HwyShedVCFractions2017.bin"
			end
		ext_veh_class_frac_vw = OpenTable("ext_veh_class_Fracts", "FFB", {ext_veh_class_frac_table},)
		ext_veh_class_table_fields = GetTableStructure(ext_veh_class_frac_vw)
		ext_veh_class_fracs = GetDataVectors(ext_veh_class_frac_vw + "|", {ext_veh_class_table_fields[2][1],ext_veh_class_table_fields[3][1],ext_veh_class_table_fields[4][1],ext_veh_class_table_fields[5][1]},)

		ext_origin_mc_array.[PassCar_VTs_A] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][1] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][1] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][1] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][1]

        ext_origin_mc_array.[PassCar_VTs_B] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][2] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][2] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][2] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][2]

        ext_origin_mc_array.[PassCar_VTs_C] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][3] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][3] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][3] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][3]

        ext_origin_mc_array.[PassCar_VTs_D] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][4] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][4] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][4] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][4]

        ext_origin_mc_array.[PassCar_VTs_E] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][5] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][5] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][5] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][5]

        ext_origin_mc_array.[PassCar_VTs_F] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][6] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][6] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][6] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][6]

		ext_origin_mc_array.[PassCar_VTs_G] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][7] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][7] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][7] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][7]

        //Sum these back up to apply to the town-based fractions
        tazid_mc_array.[PassCar_VTs] := tazid_mc_array.[PassCar_VTs_A] + tazid_mc_array.[PassCar_VTs_B] + tazid_mc_array.[PassCar_VTs_C] + tazid_mc_array.[PassCar_VTs_D] + tazid_mc_array.[PassCar_VTs_E] + tazid_mc_array.[PassCar_VTs_F] + tazid_mc_array.[PassCar_VTs_G]

		////Apply town-based fractions to get final assignable matrices by Vehicle Class
        //Open the town-based fractions table and get vectors of town-based fractions by TAZ
		if base = 2010 then do
			town_class_frac_table = new_path + "\\Input Files\\VehClassByTAZ_2011.bin"
			end
		else do
			town_class_frac_table = new_path + "\\Input Files\\VehClassByTAZ_2021.bin"
			end
			
		town_class_frac_vw = OpenTable("Town_Class_Fracts", "FFB", {town_class_frac_table},)
		town_class_table_fields = GetTableStructure(town_class_frac_vw)
		town_class_fracs = GetDataVectors(town_class_frac_vw + "|", {town_class_table_fields[3][1], town_class_table_fields[4][1], town_class_table_fields[5][1], town_class_table_fields[6][1],town_class_table_fields[7][1], town_class_table_fields[8][1], town_class_table_fields[9][1], town_class_table_fields[1][1]}, {{"Column Based", "True"}, {"Sort Order", {{town_class_table_fields[1][1], "Ascending"}}}})		

		//Apply the town-based fractions for each vehicle class with a vector/matrix multiplication
        int_origin_mc_array.[PassCar_VTs_A] := nz(int_origin_mc_array.[PassCar_VTs]*town_class_fracs[1])
        int_origin_mc_array.[PassCar_VTs_B] := nz(int_origin_mc_array.[PassCar_VTs]*town_class_fracs[2])
        int_origin_mc_array.[PassCar_VTs_C] := nz(int_origin_mc_array.[PassCar_VTs]*town_class_fracs[3])
        int_origin_mc_array.[PassCar_VTs_D] := nz(int_origin_mc_array.[PassCar_VTs]*town_class_fracs[4])
        int_origin_mc_array.[PassCar_VTs_E] := nz(int_origin_mc_array.[PassCar_VTs]*town_class_fracs[5])
        int_origin_mc_array.[PassCar_VTs_F] := nz(int_origin_mc_array.[PassCar_VTs]*town_class_fracs[6])
        int_origin_mc_array.[PassCar_VTs_G] := nz(int_origin_mc_array.[PassCar_VTs]*town_class_fracs[7])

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
        
        //Make indices for Gravity_Raw for internal, external, and all TAZs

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

		taz_layer_info = GetLayerInfo("Vermont TAZs")
        link_layer_info = GetLayerInfo("VT Region Links")
        
        Opts = null
		Opts.Input.[Current Matrix] = fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx"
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
		Opts.Input.[Input Matrix] = fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx"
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
		Opts.Input.[New Core] = "PassCar_VTs_A"
		ret_value_nc10 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_B"
		ret_value_nc11 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_C"
		ret_value_nc12 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_D"
		ret_value_nc13 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_E"
		ret_value_nc14 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_F"
		ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)
		Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs_G"
		ret_value_nc15 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)		
        Opts.Input.[New Core] = null
		Opts.Input.[New Core] = "PassCar_VTs"
		ret_value_nc16 = RunMacro("TCB Run Operation", "Add Matrix Core", Opts)

		//Establish currencies for all of the existing matrices to do math
		hbw_sd_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "HBW_SD", "TAZ IDs", "TAZ IDs")
		hbshop_sd_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "HBSHOP_SD", "TAZ IDs", "TAZ IDs")
		hbo_sd_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "HBO_SD", "TAZ IDs", "TAZ IDs")
		nhb_sd_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "NHB_SD", "TAZ IDs", "TAZ IDs")
		hbw_ld_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "HBW_LD", "TAZ IDs", "TAZ IDs")
		hbshop_ld_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "HBSHOP_LD", "TAZ IDs", "TAZ IDs")
		hbo_ld_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "HBO_LD", "TAZ IDs", "TAZ IDs")
		nhb_ld_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "NHB_LD", "TAZ IDs", "TAZ IDs")
		truck_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "TRUCK", "TAZ IDs", "TAZ IDs")
        hbo_ldef_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "HBO_EF", "TAZ IDs", "TAZ IDs")
        nhb_ldef_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "NHB_EF", "TAZ IDs", "TAZ IDs")
        truck_ef_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", "TRUCK_EF", "TAZ IDs", "TAZ IDs")

		//Add the external far trips back into the long distance cores
        hbo_ld_mc := hbo_ld_mc + hbo_ldef_mc
		nhb_ld_mc := nhb_ld_mc + nhb_ldef_mc
        truck_mc := truck_mc + truck_ef_mc
        
        //Get a handle on the Gravity output matrix
		gravity_out = OpenMatrix(fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx", )

		//Get the transpose of each of the trip matrices
		gravity_trans = TransposeMatrix(gravity_out, {{"Subset",{1,2,3,4,5,6,7,8,9,10,11,12}},{"File Name", fy_outpath + "\\Transpose" + fy_str + ".mtx"}, {"Label", "Matrix Transpose"},,,,,})
        
        //Get the transpose currencies to do math
		hbw_sd_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Transpose" + fy_str + ".mtx", "HBW_SD", "TAZ IDs", "TAZ IDs")
		hbshop_sd_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Transpose" + fy_str + ".mtx", "HBSHOP_SD", "TAZ IDs", "TAZ IDs")
		hbo_sd_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Transpose" + fy_str + ".mtx", "HBO_SD", "TAZ IDs", "TAZ IDs")
		nhb_sd_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Transpose" + fy_str + ".mtx", "NHB_SD", "TAZ IDs", "TAZ IDs")
		hbw_ld_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Transpose" + fy_str + ".mtx", "HBW_LD", "TAZ IDs", "TAZ IDs")
		hbshop_ld_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Transpose" + fy_str + ".mtx", "HBSHOP_LD", "TAZ IDs", "TAZ IDs")
		hbo_ld_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Transpose" + fy_str + ".mtx", "HBO_LD", "TAZ IDs", "TAZ IDs")
		nhb_ld_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Transpose" + fy_str + ".mtx", "NHB_LD", "TAZ IDs", "TAZ IDs")
		truck_trans_mc = RunMacro("TCB Create Matrix Currency", fy_outpath + "\\Transpose" + fy_str + ".mtx", "TRUCK", "TAZ IDs", "TAZ IDs")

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
		int_origin_mc_array = CreateMatrixCurrencies(gravity_out, "Internal TAZ IDs", "TAZ IDs",)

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

		//Allocate vehicle-trips by purpose to each of the 7 vehicle classes

		//First for Vermonters:
		//Open the internal Vehicle Class Fractions Table and read its fields into vectors
		veh_class_frac_table = new_path + "\\Input Files\\VehClassFractions2017.bin"
		veh_class_frac_vw = OpenTable("Veh_Class_Fracts", "FFB", {veh_class_frac_table},)
		veh_class_table_fields = GetTableStructure(veh_class_frac_vw)
		veh_class_fracs = GetDataVectors(veh_class_frac_vw + "|", {veh_class_table_fields[2][1],veh_class_table_fields[3][1],veh_class_table_fields[4][1],veh_class_table_fields[5][1],veh_class_table_fields[6][1],veh_class_table_fields[7][1],veh_class_table_fields[8][1],veh_class_table_fields[9][1]},)

		int_origin_mc_array.[PassCar_VTs_A] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][1] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][1] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][1] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][1] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][1] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][1] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][1] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][1]

        int_origin_mc_array.[PassCar_VTs_B] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][2] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][2] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][2] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][2] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][2] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][2] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][2] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][2]

        int_origin_mc_array.[PassCar_VTs_C] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][3] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][3] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][3] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][3] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][3] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][3] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][3] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][3]

        int_origin_mc_array.[PassCar_VTs_D] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][4] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][4] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][4] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][4] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][4] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][4] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][4] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][4]

        int_origin_mc_array.[PassCar_VTs_E] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][5] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][5] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][5] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][5] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][5] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][5] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][5] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][5]

        int_origin_mc_array.[PassCar_VTs_F] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][6] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][6] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][6] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][6] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][6] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][6] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][6] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][6]

		int_origin_mc_array.[PassCar_VTs_G] := int_origin_mc_array.[HBW_SD_VTs]*veh_class_fracs[6][7] + int_origin_mc_array.[HBSHOP_SD_VTs]*veh_class_fracs[4][7] + int_origin_mc_array.[HBO_SD_VTs]*veh_class_fracs[2][7] + int_origin_mc_array.[NHB_SD_VTs]*veh_class_fracs[8][7] + int_origin_mc_array.[HBW_LD_VTs]*veh_class_fracs[5][7] + int_origin_mc_array.[HBSHOP_LD_VTs]*veh_class_fracs[3][7] + int_origin_mc_array.[HBO_LD_VTs]*veh_class_fracs[1][7] + int_origin_mc_array.[NHB_LD_VTs]*veh_class_fracs[7][7]

		//Then for non-Vermonters:
		//Open the external Vehicle Class Fractions Table and read its fields into vectors
		ext_veh_class_frac_table = new_path + "\\Input Files\\HwyShedVCFractions2017.bin"
		ext_veh_class_frac_vw = OpenTable("ext_veh_class_Fracts", "FFB", {ext_veh_class_frac_table},)
		ext_veh_class_table_fields = GetTableStructure(ext_veh_class_frac_vw)
		ext_veh_class_fracs = GetDataVectors(ext_veh_class_frac_vw + "|", {ext_veh_class_table_fields[2][1],ext_veh_class_table_fields[3][1],ext_veh_class_table_fields[4][1],ext_veh_class_table_fields[5][1]},)

		ext_origin_mc_array.[PassCar_VTs_A] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][1] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][1] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][1] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][1]

        ext_origin_mc_array.[PassCar_VTs_B] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][2] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][2] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][2] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][2]

        ext_origin_mc_array.[PassCar_VTs_C] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][3] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][3] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][3] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][3]

        ext_origin_mc_array.[PassCar_VTs_D] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][4] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][4] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][4] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][4]

        ext_origin_mc_array.[PassCar_VTs_E] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][5] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][5] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][5] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][5]

        ext_origin_mc_array.[PassCar_VTs_F] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][6] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][6] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][6] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][6]

		ext_origin_mc_array.[PassCar_VTs_G] := ext_origin_mc_array.[HBW_LD_VTs]*ext_veh_class_fracs[3][7] + ext_origin_mc_array.[HBSHOP_LD_VTs]*ext_veh_class_fracs[2][7] + ext_origin_mc_array.[HBO_LD_VTs]*ext_veh_class_fracs[1][7] + ext_origin_mc_array.[NHB_LD_VTs]*ext_veh_class_fracs[4][7]

        //Sum these back up to apply to the town-based fractions
        tazid_mc_array.[PassCar_VTs] := tazid_mc_array.[PassCar_VTs_A] + tazid_mc_array.[PassCar_VTs_B] + tazid_mc_array.[PassCar_VTs_C] + tazid_mc_array.[PassCar_VTs_D] + tazid_mc_array.[PassCar_VTs_E] + tazid_mc_array.[PassCar_VTs_F] + tazid_mc_array.[PassCar_VTs_G]

		//Open the table of growth rates
		class_change_table_spec = SplitPath(growth_table)
		class_change_table = class_change_table_spec[1] + class_change_table_spec[2] + "VehClassRawChangeByTAZ.bin"
		class_change_vw = OpenTable("2011-2021 Class Change", "FFB", {class_change_table})
		class_change_fields = GetTableStructure(class_change_vw)
		class_change_rates = GetDataVectors(class_change_vw + "|", {class_change_fields[3][1], class_change_fields[4][1], class_change_fields[5][1], class_change_fields[6][1], class_change_fields[7][1], class_change_fields[8][1], class_change_fields[9][1], class_change_fields[1][1]}, {{"Column Based", "True"}, {"Sort Order", {{class_change_fields[1][1], "Ascending"}}}})

		//Apply changes separately for period < 11 and period > 10
		if period < 11 then do 
			TAZ_class_counts_table = new_path + "\\Input Files\\VehClassCountsByTAZ_2011.bin"
			growth_period = period - 1
			end
		else do
			TAZ_class_counts_table = new_path + "\\Input Files\\VehClassCountsByTAZ_2021.bin"
			growth_period = period - 11
			end

		//Open the town-based fractions table and get vectors of town-based fractions by TAZ
		TAZ_class_counts_vw = OpenTable("TAZ_Class_Fracts", "FFB", {TAZ_class_counts_table},)
		TAZ_class_table_fields = GetTableStructure(TAZ_class_counts_vw)
		TAZ_class_counts = GetDataVectors(TAZ_class_counts_vw + "|", {TAZ_class_table_fields[3][1], TAZ_class_table_fields[4][1], TAZ_class_table_fields[5][1], TAZ_class_table_fields[6][1],TAZ_class_table_fields[7][1], TAZ_class_table_fields[8][1], TAZ_class_table_fields[9][1], TAZ_class_table_fields[1][1]}, {{"Column Based", "True"}, {"Sort Order", {{TAZ_class_table_fields[1][1], "Ascending"}}}})
		TAZ_class_counts_A = TAZ_class_counts[1]*Pow(class_change_rates[1] + 1, growth_period)
		TAZ_class_counts_B = TAZ_class_counts[2]*Pow(class_change_rates[2] + 1, growth_period)
		TAZ_class_counts_C = TAZ_class_counts[3]*Pow(class_change_rates[3] + 1, growth_period)
		TAZ_class_counts_D = TAZ_class_counts[4]*Pow(class_change_rates[4] + 1, growth_period)
		TAZ_class_counts_E = TAZ_class_counts[5]*Pow(class_change_rates[5] + 1, growth_period)
		TAZ_class_counts_F = TAZ_class_counts[6]*Pow(class_change_rates[6] + 1, growth_period)
		TAZ_class_counts_G = TAZ_class_counts[7]*Pow(class_change_rates[7] + 1, growth_period)
		class_counts_sum = TAZ_class_counts_A + TAZ_class_counts_B + TAZ_class_counts_C + TAZ_class_counts_D + TAZ_class_counts_E + TAZ_class_counts_F + TAZ_class_counts_G
		TAZ_class_fracs_A = TAZ_class_counts_A / class_counts_sum
		TAZ_class_fracs_B = TAZ_class_counts_B / class_counts_sum
		TAZ_class_fracs_C = TAZ_class_counts_C / class_counts_sum
		TAZ_class_fracs_D = TAZ_class_counts_D / class_counts_sum
		TAZ_class_fracs_E = TAZ_class_counts_E / class_counts_sum
		TAZ_class_fracs_F = TAZ_class_counts_F / class_counts_sum
		TAZ_class_fracs_G = TAZ_class_counts_G / class_counts_sum 

		//Apply the TAZ-based fractions for each vehicle class to update the vehicle class matrices
        int_origin_mc_array.[PassCar_VTs_A] := nz(int_origin_mc_array.[PassCar_VTs]*TAZ_class_fracs_A)
        int_origin_mc_array.[PassCar_VTs_B] := nz(int_origin_mc_array.[PassCar_VTs]*TAZ_class_fracs_B)
        int_origin_mc_array.[PassCar_VTs_C] := nz(int_origin_mc_array.[PassCar_VTs]*TAZ_class_fracs_C)
        int_origin_mc_array.[PassCar_VTs_D] := nz(int_origin_mc_array.[PassCar_VTs]*TAZ_class_fracs_D)
        int_origin_mc_array.[PassCar_VTs_E] := nz(int_origin_mc_array.[PassCar_VTs]*TAZ_class_fracs_E)
        int_origin_mc_array.[PassCar_VTs_F] := nz(int_origin_mc_array.[PassCar_VTs]*TAZ_class_fracs_F)
		int_origin_mc_array.[PassCar_VTs_G] := nz(int_origin_mc_array.[PassCar_VTs]*TAZ_class_fracs_G)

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