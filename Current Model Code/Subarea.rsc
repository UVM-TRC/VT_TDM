Macro "Subarea" (vtm_map, period, dist_coeffs, out_path, rn_nc, nMC, conv)

	RunMacro("TCB Init")

	by = 2010
	fy = by + period
	fy_str = R2S(fy)
	fy_outpath = out_path + "\\" + "Forecast_Year_" + R2S(fy)
	sub_outpath = out_path + "\\" + "Forecast_Year_" + R2S(fy) + "\\Subarea Outputs"
	CreateDirectory(sub_outpath)
	
	//Open the map and get necessary layer info
	om10 = OpenMap(vtm_map, { })
	taz_layer_info = GetLayerInfo("Vermont TAZs")
	link_layer_info = GetLayerInfo("VT Region Links")
	dbd_name = link_layer_info[11]
	TAZ_name = taz_layer_info[11]
	node_lyr = GetNodeLayer(dbd_name)
	
	SetLayer(TAZ_name)
	Sort_TAZ.[Sort Order] = {{"[TAZ ID]", "Ascending"}}
	vTAZ = GetDataVectors(TAZ_name + "|", {"[TAZ ID]", "Subarea"}, Sort_TAZ)
	aTAZTAZ = VectorToArray(vTAZ[1])
	aTAZSub = VectorToArray(vTAZ[2])

	SetLayer(node_lyr)
	num = SelectByQuery("Centroids", "Several", "Select * where Centroid = 1", )
	Sort_Centroid.[Sort Order] = {{"[TAZ_ID]", "Ascending"}}
	vNode = GetDataVectors(node_lyr + "|Centroids", {"TAZ_ID", "ID"}, Sort_Centroid)
	aNodeTAZ = VectorToArray(vNode[1])
	aNodeID = VectorToArray(vNode[2])
	
	TAZNode_name = sub_outpath + "\\" + "TAZNode.bin"
	vwCorr = CreateTable("Corr", TAZNode_name, "FFB", {{"TAZ", "Integer", 8, , }, {"OldNode", "Integer", 8, , }, {"NewNode", "Integer", 8, , }, {"Share", "Real", 8, 5, }})
	
	for i = 1 to aTAZTAZ.length do
		if aTAZSub[i] <> 1 then do
			rh = AddRecord("Corr", {{"TAZ", aTAZTAZ[i]}, {"OldNode", aNodeID[i]}, {"NewNode", aNodeID[i]}, {"Share", 1.0}})		
            end
		else do
			SetView(node_lyr)
			n = SelectByQuery("OneTAZ", "Several", "Select * where TAZ_ID = " + String(aTAZTAZ[i]) + " and Demand_Node = 1", )
			vShare = GetDataVectors(node_lyr + "|" + "OneTAZ", {"ID", "TAZ_share"},)
			aNewNode = VectorToArray(vShare[1])
			aShare = VectorToArray(vShare[2])
			for j = 1 to n do
				rh = AddRecord("Corr", {{"TAZ", aTAZTAZ[i]}, {"OldNode", aNodeID[i]}, {"NewNode", aNewNode[j]}, {"Share", aShare[j]}})
				end
            end
        end
	
	//Open the gravity matrix to create the expanded trip matrix
	tt_name = fy_outpath + "\\Gravity_Raw" + fy_str + ".mtx"
	mTT = OpenMatrix(tt_name,)
	aTT = GetMatrixIndexIDs(mTT, "TAZ IDs")
	aCores = GetMatrixCoreNames(mTT)
		
	// Load the node shares	
	Sort_NewNode.[Sort Order] = {{"NewNode", "Ascending"}}
	v = GetDataVectors(vwCorr + "|", {"TAZ", "NewNode", "Share"}, Sort_NewNode)
	aTAZ = VectorToArray(v[1])
	aNode = VectorToArray(v[2])
	aShare = VectorToArray(v[3])	
	
	//Control the loop to only include the last two cores (trucks and passenger vehicles)
	y = aCores.length // switch this calls the PassCar_VTs
	z = aCores.length - 8 // switch this now calls the TRUCK_VTs

	temp_name = sub_outpath + "\\" + "Temp.mtx"
	mTemp = CreateMatrix({vwCorr + "|", "NewNode", "Node"}, {TAZ_name + "|", "[TAZ ID]", "ID"}, {{"File Name", temp_name}, {"Type", "Float"}, {"Label", "Temporary Trip Tables"}, {"Tables", {aCores[z], aCores[y]}}})
	
	expTT_name = sub_outpath + "\\" + "expTT.mtx"	
	mExp = CreateMatrix({vwCorr + "|", "NewNode", "Node"}, {vwCorr + "|", "NewNode", "Node"}, {{"File Name", expTT_name}, {"Type", "Float"}, {"Label", "Expanded Trip Tables"}, {"Tables", {aCores[z], aCores[y]}}})

	CreateProgressBar("Tables", "True")
	
	for p = 1 to 2 do // change to loop through p was previously overwriting m
	
		if p = 1 then do // change to loop through p was previously overwriting m 
			m = y
			end
		else do
			m = z
			end

		stat = UpdateProgressBar("Expanding Trip Matrix", R2I(m*100/aCores.length))
		
		CreateProgressBar("", "True")
		
		//fraction of cells in first matrix expansion block for use in progress bar
		frac =  (aTAZTAZ.length * aTAZ.length) / (aTAZTAZ.length * aTAZ.length + aTAZ.length * aTAZ.length) 
	
		mcTT = CreateMatrixCurrency(mTT, aCores[m], "TAZ IDs", "TAZ IDs",)
		mcTemp = CreateMatrixCurrency(mTemp, aCores[m], "Node", "ID",)
		
		for i = 1 to aTAZ.length do
			vRow = GetMatrixVector(mcTT, {{"Row", aTAZ[i]}})
			vRow = vRow * aShare[i]
			SetMatrixVector(mcTemp, vRow, {{"Row", aNode[i]}})
			stat = UpdateProgressBar("", R2I(100 * frac * i /aTAZ.length))
            end
	
		mcExp = CreateMatrixCurrency(mExp, aCores[m], "Node", "Node",)	
		
		for i = 1 to aTAZ.length do
			vCol = GetMatrixVector(mcTemp, {{"Column", aTAZ[i]}})
			vCol = vCol * aShare[i]
			SetMatrixVector(mcExp, vCol, {{"Column", aNode[i]}})
			stat = UpdateProgressBar("", R2I(100 * (frac + (1 - frac) * i / aTAZ.length)))
            end		
		
		DestroyProgressBar()
		
        end
	
	DestroyProgressBar()
	ResetProgressWindow()    // Return to previous maximum number of progress bars
	
	mTT = null
	mcTT = null
	mOut = null
	mcOut = null
	mTemp = null
	mcTemp = null

	DeleteFile(temp_name)
	
	//Activate a new network with the links that will have been constructed by fy
	main_path = SplitPath(dist_coeffs)
	input_dir = main_path[1] + main_path[2]
		
	if fy < 2026 then do
		if fy < 2021 then do
			if fy < 2016 then do
				CopyFile(input_dir + "2015modelnet.net", sub_outpath + "\\exp_2015modelnet.net")
				SetMapNetworkFileName(om10, sub_outpath + "\\exp_2015modelnet.net")
				net_name = ReadNetwork(sub_outpath + "\\exp_2015modelnet.net")
				end
			else do
				CopyFile(input_dir + "2020modelnet.net", sub_outpath + "\\exp_2020modelnet.net")
				SetMapNetworkFileName(om10, sub_outpath + "\\exp_2020modelnet.net")
				net_name = ReadNetwork(sub_outpath + "\\exp_2020modelnet.net")
				end
			end
		else do
			CopyFile(input_dir + "2025modelnet.net", sub_outpath + "\\exp_2025modelnet.net")
			SetMapNetworkFileName(om10, sub_outpath + "\\exp_2025modelnet.net")
			net_name = ReadNetwork(sub_outpath + "\\exp_2025modelnet.net")
			end
		end	
	else do
		CopyFile(input_dir + "2035modelnet.net", sub_outpath + "\\exp_2035modelnet.net")
		SetMapNetworkFileName(om10, sub_outpath + "\\exp_2035modelnet.net")
		net_name = ReadNetwork(sub_outpath + "\\exp_2035modelnet.net")
		end
	
	//Run the MMA assignment with the intact network and the expanded trip matrix
	
	link_path = SplitPath(link_layer_info[10])

	Opts = null
	Opts.Input.Database = link_layer_info[10]
	Opts.Input.Network = net_name
	Opts.Input.[OD Matrix Currency] = mcExp
	Opts.Input.[Exclusion Link Sets] = {{link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Trucks", "Select * where NoTrucks = 1"}, {link_layer_info[10] + "|" + link_layer_info[11], link_layer_info[11], "No Traffic", "Select * where NoTraffic = 1"}}
	Opts.Field.[Turn Attributes] = { , }
	Opts.Field.[Class Names] = {"TRUCK_VTs", "PassCar_VTs"}
	Opts.Field.[Operating Cost Fields] = {"None", "None"}
	Opts.Field.[Fixed Toll Fields] = {"n/a", "n/a"}
	Opts.Field.[PCE Fields] = {"None", "None"}
	Opts.Field.[VDF Fld Names] = {"FF_Time", "Daily_Cap", "Alpha", "Beta", "None"}
	Opts.Global.[Load Method] = "UE"
	Opts.Global.[Loading Multiplier] = 1
	Opts.Global.[N Conjugate] = 2
	Opts.Global.Convergence = conv
	Opts.Global.Iterations = 500
	Opts.Global.[Stoch Error] = 5
	Opts.Global.[Stochastic Function] = "Normal"
	Opts.Global.[Number of Classes] = 2
	Opts.Global.[Class PCEs] = {1, 1}
	Opts.Global.[Class VOIs] = {1, 1}
	Opts.Global.[VDF DLL] = "bpr.vdf"
	Opts.Global.[VDF Defaults] = {, , 0.15, 4, 0}
	Opts.Output.[Flow Table] = sub_outpath + "\\Subarea_LinkFlow.bin"
	Opts.Output.[Iteration Log] = sub_outpath + "\\Subarea_IterationLog.bin"

	ret_value_mma_fy = RunMacro("TCB Run Procedure", "MMA", Opts, &Ret)
	
	SYSTIME = Ret[2].[Total VHT]
	
	//Run the Network Criticality process if the checkbox was checked
	if rn_nc = 1 then do
		RunMacro("Network Criticality", vtm_map, nMC, sub_outpath, net_name, mcExp, SYSTIME, conv)
		end
		
	//Or close everything and void the Opts
	else do
	
		CloseMap(om10)
		vws = GetViewNames()
		
		for i = 1 to vws.length do
			CloseView(vws[i])
			end
		
		vws = GetViewNames()
		Opts = null
		
		end
	
endMacro