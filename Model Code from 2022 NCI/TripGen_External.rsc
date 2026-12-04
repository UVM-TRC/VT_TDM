Macro "P-A Balance and External Generation" (out_path, vtm_map, voef_table, forecast, period)

	RunMacro("TCB Init")
	
	//Open the map
	om3 = OpenMap(vtm_map, { })

	//Get taz layer info
	taz_layer_info = GetLayerInfo("Vermont TAZs")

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
	
		//Adjust the total attractions to balance with the productions for the home-based purposes

		Opts = null
		Opts.Input.[Data View Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "Internal", "Select * where [TAZ ID] < 930"}
		Opts.Field.[Vector 1] = {taz_layer_info[11] + "." + "[HBW_SD_P]", taz_layer_info[11] + "." + "[HBW_LD_P]", taz_layer_info[11] + "." + "[HBSHOP_SD_P]", taz_layer_info[11] + "." + "[HBSHOP_LD_P]", taz_layer_info[11] + "." + "[HBO_SD_P]", taz_layer_info[11] + "." + "[HBO_LD_P]", taz_layer_info[11] + "." + "[TRUCK_P]"}
		Opts.Field.[Vector 2] = {taz_layer_info[11] + "." + "[HBW_SD_A]", taz_layer_info[11] + "." + "[HBW_LD_A]", taz_layer_info[11] + "." + "[HBSHOP_SD_A]", taz_layer_info[11] + "." + "[HBSHOP_LD_A]", taz_layer_info[11] + "." + "[HBO_SD_A]", taz_layer_info[11] + "." + "[HBO_LD_A]", taz_layer_info[11] + "." + "[TRUCK_A]"}

		ret_value_balance = RunMacro("TCB Run Procedure", "Balance", Opts, &Ret)

		//Fill the trip columns in the taz view for external-local trips, using the external fractions and VT Trips field
		
		taz_viewfs = GetFields(taz_layer_info[11], "All")
		ext_set = SelectByQuery("External", "Several", "Select * where [TAZ ID] > 929",)
		taz_view_vecs = GetDataVectors(taz_layer_info[11] + "|External", taz_viewfs[1], )
		
		nTAZs = taz_view_vecs[1].Length
        
        tot_hbo_ef_p = 0
        tot_nhb_ef_p = 0
        tot_truck_ef_p = 0
        tot_hbo_ef_attracts = 0
        tot_nhb_ef_attracts = 0
        tot_truck_ef_attracts = 0
		
		for t = 1 to nTAZs do
        
        //Fill the external close (short and long distance)
			if taz_view_vecs[11][t] < 21 then do
                //HBO_P_SD
				taz_view_vecs[23][t] = taz_view_vecs[21][t]*extfract[5]*occRates[10]/2
                //HBO_P_LD
				taz_view_vecs[24][t] = taz_view_vecs[21][t]*extfract[6]*occRates[12]/2
                //HBO_A_SD
				taz_view_vecs[25][t] = taz_view_vecs[21][t]*extfract[5]*occRates[10]/2
                //HBO_A_LD
				taz_view_vecs[26][t] = taz_view_vecs[21][t]*extfract[6]*occRates[12]/2
                //HBSHOP_P_SD
				taz_view_vecs[27][t] = taz_view_vecs[21][t]*extfract[3]*occRates[6]/2
                //HBSHOP_P_LD
				taz_view_vecs[28][t] = taz_view_vecs[21][t]*extfract[4]*occRates[8]/2
                //HBSHOP_A_SD
				taz_view_vecs[29][t] = taz_view_vecs[21][t]*extfract[3]*occRates[6]/2
                //HBSHOP_A_LD
				taz_view_vecs[30][t] = taz_view_vecs[21][t]*extfract[4]*occRates[8]/2
                //HBW_P_SD
				taz_view_vecs[31][t] = taz_view_vecs[21][t]*extfract[1]*occRates[2]/2
                //HBW_P_LD
				taz_view_vecs[32][t] = taz_view_vecs[21][t]*extfract[2]*occRates[4]/2
                //HBW_A_SD
				taz_view_vecs[33][t] = taz_view_vecs[21][t]*extfract[1]*occRates[2]/2
                //HBW_A_LD
				taz_view_vecs[34][t] = taz_view_vecs[21][t]*extfract[2]*occRates[4]/2
                //NHB_P_SD
				taz_view_vecs[35][t] = taz_view_vecs[21][t]*extfract[7]*occRates[14]/2
                //NHB_P_LD
				taz_view_vecs[36][t] = taz_view_vecs[21][t]*extfract[8]*occRates[16]/2
                //NHB_A_SD
				taz_view_vecs[37][t] = taz_view_vecs[21][t]*extfract[7]*occRates[14]/2
                //NHB_A_LD
				taz_view_vecs[38][t] = taz_view_vecs[21][t]*extfract[8]*occRates[16]/2
                //TRUCK_P
				taz_view_vecs[39][t] = taz_view_vecs[22][t]/2
                //TRUCK_A
				taz_view_vecs[40][t] = taz_view_vecs[22][t]/2
				end
                
        //Fill the external far (greater than 20 miles away)
			else do
                //HBO_EF_P
                taz_view_vecs[41][t] = taz_view_vecs[21][t]*extfract[13]*occRates[12]/2
                tot_hbo_ef_p = tot_hbo_ef_p + taz_view_vecs[41][t]
                //HBO_EF_A
                taz_view_vecs[42][t] = 0
				//NHB_EF_P
                taz_view_vecs[43][t] = taz_view_vecs[21][t]*extfract[14]*occRates[16]/2
                tot_nhb_ef_p = tot_nhb_ef_p + taz_view_vecs[43][t]
                //NHB_EF_A
                taz_view_vecs[44][t] = 0
                //TRUCK_EF_P
				taz_view_vecs[45][t] = taz_view_vecs[22][t]/2
                tot_truck_ef_p = tot_truck_ef_p + taz_view_vecs[45][t]
                //TRUCK_EF_A
                taz_view_vecs[46][t] = 0
				end
			end
            
		full_set = SelectByQuery("TAZs", "Several", "Select * where [TAZ ID] > 0",)
		full_taz_vecs = GetDataVectors(taz_layer_info[11] + "|TAZs", taz_viewfs[1], )
		
		n_all = full_taz_vecs[1].Length
            
        for s = 1 to n_all do
            // Remove negative values from Truck attractions
            if full_taz_vecs[40][s] < 0 then do 
                full_taz_vecs[40][s] = 0
                end
            else do
                full_taz_vecs[40][s] = full_taz_vecs[40][s]
                end
                
            tot_hbo_ef_attracts = tot_hbo_ef_attracts + full_taz_vecs[19][s]
            tot_nhb_ef_attracts = tot_nhb_ef_attracts + full_taz_vecs[20][s]
            tot_truck_ef_attracts = tot_truck_ef_attracts + full_taz_vecs[13][s] + full_taz_vecs[14][s] + full_taz_vecs[15][s] + full_taz_vecs[16][s] + full_taz_vecs[17][s]
            
            end
           
        //Assign balanced external-far attracted trips based on the fraction of the attractions at the TAZ
           
        for q = 1 to n_all do
  
            full_taz_vecs[42][q] = tot_hbo_ef_p*(full_taz_vecs[19][q]/tot_hbo_ef_attracts)
            full_taz_vecs[44][q] = tot_nhb_ef_p*(full_taz_vecs[20][q]/tot_nhb_ef_attracts)
            full_taz_vecs[46][q] = tot_truck_ef_p*((full_taz_vecs[13][q] + full_taz_vecs[14][q] + full_taz_vecs[15][q] + full_taz_vecs[16][q] + full_taz_vecs[17][q])/tot_truck_ef_attracts)
            
            end
		
		SetDataVectors(taz_layer_info[11] + "|External", {{"[HBW_SD_P]", taz_view_vecs[31]}, {"[HBW_LD_P]", taz_view_vecs[32]}, {"[HBSHOP_SD_P]", taz_view_vecs[27]}, {"[HBSHOP_LD_P]", taz_view_vecs[28]}, {"[HBO_SD_P]", taz_view_vecs[23]}, {"[HBO_LD_P]", taz_view_vecs[24]}, {"[NHB_SD_P]", taz_view_vecs[35]}, {"[NHB_LD_P]", taz_view_vecs[36]}, {"[HBW_SD_A]", taz_view_vecs[33]}, {"[HBW_LD_A]", taz_view_vecs[34]}, {"[HBSHOP_SD_A]", taz_view_vecs[29]}, {"[HBSHOP_LD_A]", taz_view_vecs[30]}, {"[HBO_SD_A]", taz_view_vecs[25]}, {"[HBO_LD_A]", taz_view_vecs[26]}, {"[NHB_SD_A]", taz_view_vecs[37]}, {"[NHB_LD_A]", taz_view_vecs[38]}, {"[TRUCK_P]", taz_view_vecs[39]}, {"[HBO_EF_P]", taz_view_vecs[41]}, {"[NHB_EF_P]", taz_view_vecs[43]}, {"[TRUCK_EF_P]", taz_view_vecs[45]}}, )
        
        SetDataVectors(taz_layer_info[11] + "|", {{"[TRUCK_A]", full_taz_vecs[40]}, {"[HBO_EF_A]", full_taz_vecs[42]}, {"[NHB_EF_A]", full_taz_vecs[44]}, {"[TRUCK_EF_A]", full_taz_vecs[46]}}, )

		//Export the balanced trip table
		ExportView(taz_layer_info[11] + "|", "FFB", out_path + "\\balanced_trip_table.bin", , )
            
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
	
		//Now adjust the total attractions to balance with the productions for the internal home-based purposes
		Opts = null
		Opts.Input.[Data View Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], "Internal", "Select * where [TAZ ID] < 930"}
		Opts.Field.[Vector 1] = {taz_layer_info[11] + "." + "[HBW_SD_PFY]", taz_layer_info[11] + "." + "[HBW_LD_PFY]", taz_layer_info[11] + "." + "[HBSHOP_SD_PFY]", taz_layer_info[11] + "." + "[HBSHOP_LD_PFY]", taz_layer_info[11] + "." + "[HBO_SD_PFY]", taz_layer_info[11] + "." + "[HBO_LD_PFY]", taz_layer_info[11] + "." + "[TRUCK_PFY]"}
		Opts.Field.[Vector 2] = {taz_layer_info[11] + "." + "[HBW_SD_AFY]", taz_layer_info[11] + "." + "[HBW_LD_AFY]", taz_layer_info[11] + "." + "[HBSHOP_SD_AFY]", taz_layer_info[11] + "." + "[HBSHOP_LD_AFY]", taz_layer_info[11] + "." + "[HBO_SD_AFY]", taz_layer_info[11] + "." + "[HBO_LD_AFY]", taz_layer_info[11] + "." + "[TRUCK_AFY]"}

		ret_value_balancefy = RunMacro("TCB Run Procedure", "Balance", Opts, &Ret)

		//Fill the trip columns in the taz view for external-local trips, using the external fractions and VT Trips field
		
		taz_viewfs = GetFields(taz_layer_info[11], "All")
		ext_set = SelectByQuery("External", "Several", "Select * where [TAZ ID] > 929",)
		taz_view_vecs = GetDataVectors(taz_layer_info[11] + "|External", taz_viewfs[1], )
		
		nTAZs = taz_view_vecs[1].Length
        
        tot_hbo_ef_p_fy = 0
        tot_nhb_ef_p_fy = 0
        tot_hbo_ef_attracts_fy = 0
        tot_nhb_ef_attracts_fy = 0
        tot_truck_ef_p_fy = 0
        tot_truck_ef_attracts_fy = 0
        
        for t = 1 to nTAZs do
        
            //Fill the external close (short and long distance)
			if taz_view_vecs[11][t] < 31 then do
                //HBO_P_SDFY
				taz_view_vecs[57][t] = taz_view_vecs[55][t]*extfract[5]*occRates[10]/2
                //HBO_P_LDFY
				taz_view_vecs[58][t] = taz_view_vecs[55][t]*extfract[6]*occRates[12]/2
                //HBO_A_SDFY
				taz_view_vecs[59][t] = taz_view_vecs[55][t]*extfract[5]*occRates[10]/2
                //HBO_A_LDFY
				taz_view_vecs[60][t] = taz_view_vecs[55][t]*extfract[6]*occRates[12]/2
                //HBSHOP_P_SDFY
				taz_view_vecs[61][t] = taz_view_vecs[55][t]*extfract[3]*occRates[6]/2
                //HBSHOP_P_LDFY
				taz_view_vecs[62][t] = taz_view_vecs[55][t]*extfract[4]*occRates[8]/2
                //HBSHOP_A_SDFY
				taz_view_vecs[63][t] = taz_view_vecs[55][t]*extfract[3]*occRates[6]/2
                //HBSHOP_A_LDFY
				taz_view_vecs[64][t] = taz_view_vecs[55][t]*extfract[4]*occRates[8]/2
                //HBW_P_SDFY
				taz_view_vecs[65][t] = taz_view_vecs[55][t]*extfract[1]*occRates[2]/2
                //HBW_P_LDFY
				taz_view_vecs[66][t] = taz_view_vecs[55][t]*extfract[2]*occRates[4]/2
                //HBW_A_SDFY
				taz_view_vecs[67][t] = taz_view_vecs[55][t]*extfract[1]*occRates[2]/2
                //HBW_A_LDFY
				taz_view_vecs[68][t] = taz_view_vecs[55][t]*extfract[2]*occRates[4]/2
                //NHB_P_SDFY
				taz_view_vecs[69][t] = taz_view_vecs[55][t]*extfract[7]*occRates[14]/2
                //NHB_P_LDFY
				taz_view_vecs[70][t] = taz_view_vecs[55][t]*extfract[8]*occRates[16]/2
                //NHB_A_SDFY
				taz_view_vecs[71][t] = taz_view_vecs[55][t]*extfract[7]*occRates[14]/2
                //NHB_A_LDFY
				taz_view_vecs[72][t] = taz_view_vecs[55][t]*extfract[8]*occRates[16]/2
                //TRUCK_PFY
				taz_view_vecs[73][t] = taz_view_vecs[56][t]/2
                //TRUCK_AFY
				taz_view_vecs[74][t] = taz_view_vecs[56][t]/2
				end
                
        //Fill the external far (greater than 30 miles away)
			else do
                //HBO_P_EFFY
                taz_view_vecs[75][t] = taz_view_vecs[55][t]*extfract[13]*occRates[12]/2
                tot_hbo_ef_p_fy = tot_hbo_ef_p_fy + taz_view_vecs[75][t]
                //HBO_A_EFFY
				taz_view_vecs[76][t] = 0
				//NHB_P_EFFY
                taz_view_vecs[77][t] = taz_view_vecs[55][t]*extfract[14]*occRates[16]/2
                tot_nhb_ef_p_fy = tot_nhb_ef_p_fy + taz_view_vecs[77][t]
                //NHB_A_EFFY
				taz_view_vecs[78][t] = 0
                //TRUCK_P_EFFY
				taz_view_vecs[79][t] = taz_view_vecs[56][t]/2
                tot_truck_ef_p_fy = tot_truck_ef_p_fy + taz_view_vecs[79][t]
                //TRUCK_A_EFFY
				taz_view_vecs[80][t] = 0
				end
			end

		full_set = SelectByQuery("TAZs", "Several", "Select * where [TAZ ID] > 0",)
		full_taz_vecs = GetDataVectors(taz_layer_info[11] + "|TAZs", taz_viewfs[1], )
		
		n_all = full_taz_vecs[1].Length
           
        //Assign balanced external-far attracted trips based on the fraction of the attractions at the TAZ
            
        for s = 1 to n_all do
            // Remove negative values from Truck attractions
            if full_taz_vecs[74][s] < 0 then do 
                full_taz_vecs[74][s] = 0
                end
            else do
                full_taz_vecs[74][s] = full_taz_vecs[74][s]
                end
            tot_hbo_ef_attracts_fy = tot_hbo_ef_attracts_fy + full_taz_vecs[53][s]
            tot_nhb_ef_attracts_fy = tot_nhb_ef_attracts_fy + full_taz_vecs[54][s]
            tot_truck_ef_attracts_fy = tot_truck_ef_attracts_fy + full_taz_vecs[47][s] + full_taz_vecs[48][s] + full_taz_vecs[49][s] + full_taz_vecs[50][s] + full_taz_vecs[51][s]
            end
            
        for q = 1 to n_all do
  
            full_taz_vecs[76][q] = tot_hbo_ef_p_fy*(full_taz_vecs[53][q]/tot_hbo_ef_attracts_fy)
            full_taz_vecs[78][q] = tot_nhb_ef_p_fy*(full_taz_vecs[54][q]/tot_nhb_ef_attracts_fy)
            full_taz_vecs[80][q] = tot_truck_ef_p_fy*((full_taz_vecs[47][q] + full_taz_vecs[48][q] + full_taz_vecs[49][q] + full_taz_vecs[50][q] + full_taz_vecs[51][q])/tot_truck_ef_attracts_fy)
            
            end

		SetDataVectors(taz_layer_info[11] + "|External", {{"[HBW_SD_PFY]", taz_view_vecs[65]}, {"[HBW_LD_PFY]", taz_view_vecs[66]}, {"[HBSHOP_SD_PFY]", taz_view_vecs[61]}, {"[HBSHOP_LD_PFY]", taz_view_vecs[62]}, {"[HBO_SD_PFY]", taz_view_vecs[57]}, {"[HBO_LD_PFY]", taz_view_vecs[58]}, {"[NHB_SD_PFY]", taz_view_vecs[69]}, {"[NHB_LD_PFY]", taz_view_vecs[70]}, {"[HBW_SD_AFY]", taz_view_vecs[67]}, {"[HBW_LD_AFY]", taz_view_vecs[68]}, {"[HBSHOP_SD_AFY]", taz_view_vecs[63]}, {"[HBSHOP_LD_AFY]", taz_view_vecs[64]}, {"[HBO_SD_AFY]", taz_view_vecs[59]}, {"[HBO_LD_AFY]", taz_view_vecs[60]}, {"[NHB_SD_AFY]", taz_view_vecs[71]}, {"[NHB_LD_AFY]", taz_view_vecs[72]}, {"[TRUCK_PFY]", taz_view_vecs[73]}, {"[HBO_EF_PFY]", taz_view_vecs[75]}, {"[NHB_EF_PFY]", taz_view_vecs[77]}, {"[TRUCK_EF_PFY]", taz_view_vecs[79]}}, )
        
        SetDataVectors(taz_layer_info[11] + "|", {{"[TRUCK_AFY]", full_taz_vecs[74]}, {"[HBO_EF_AFY]", full_taz_vecs[76]}, {"[NHB_EF_AFY]", full_taz_vecs[78]}, {"[TRUCK_EF_AFY]", full_taz_vecs[80]}}, )
		
		//Export an output trip table
		ExportView(taz_layer_info[11] + "|", "FFB", fy_outpath + "\\" + fy_str + "balanced_trip_table.bin", , )
		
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