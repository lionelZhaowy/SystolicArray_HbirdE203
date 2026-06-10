Sequential(
  (fc1): Linear(in_features=784, out_features=64, bias=True)
  (relu1): ReLU()
  (drop1): Dropout(p=0.2, inplace=False)
  (fc2): Linear(in_features=64, out_features=64, bias=True)
  (relu2): ReLU()
  (drop2): Dropout(p=0.2, inplace=False)
  (fc3): Linear(in_features=64, out_features=32, bias=True)
  (relu3): ReLU()
  (drop3): Dropout(p=0.2, inplace=False)
  (fc4): Linear(in_features=32, out_features=16, bias=True)
  (relu4): ReLU()
  (drop4): Dropout(p=0.2, inplace=False)
  (out): Linear(in_features=16, out_features=10, bias=True)
)

------------------------------Happy every day! :)---------------------------------
-----------------------------Author: Peiyi & Ping---------------------------------
        Layer (type)         Output Shape      O-Size(MB)       Param #      P-Size(MB)
==================================================================================
            Linear-1               [1, 64] 0.000244140625 MB        50,240 0.191650390625 MB
              ReLU-2               [1, 64] 0.000244140625 MB             0          0.0 MB
           Dropout-3               [1, 64] 0.000244140625 MB             0          0.0 MB
            Linear-4               [1, 64] 0.000244140625 MB         4,160 0.015869140625 MB
              ReLU-5               [1, 64] 0.000244140625 MB             0          0.0 MB
           Dropout-6               [1, 64] 0.000244140625 MB             0          0.0 MB
            Linear-7               [1, 32] 0.0001220703125 MB         2,080 0.0079345703125 MB
              ReLU-8               [1, 32] 0.0001220703125 MB             0          0.0 MB
           Dropout-9               [1, 32] 0.0001220703125 MB             0          0.0 MB
           Linear-10               [1, 16] 6.103515625e-05 MB           528 0.00201416015625 MB
             ReLU-11               [1, 16] 6.103515625e-05 MB             0          0.0 MB
          Dropout-12               [1, 16] 6.103515625e-05 MB             0          0.0 MB
           Linear-13               [1, 10] 3.814697265625e-05 MB           170 0.00064849853515625 MB
================================================================
Total params: 57,178
Trainable params: 57,178
Non-trainable params: 0
----------------------------------------------------------------
Input size (MB): 0.00
Forward/backward pass size (MB): 0.00
Params size (MB): 0.22
Estimated Total Size (MB): 0.23
---------------------------------------------------------------